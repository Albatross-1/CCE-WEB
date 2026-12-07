#!/usr/bin/env bash
# Standalone, read-only CCE check. Exit 0/pass, 1/fail, 2/manual.
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-26"

import glob
import re
from collections import namedtuple
from pathlib import Path

MAIN = Path("/etc/nginx/nginx.conf")
TOKEN = re.compile(
    r"""\s+|\#[^\n]*|'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|[;{}]|"""
    r"""(?:\\.|\$\{[a-zA-Z0-9_]+\}|[^\s;{}'"\\#])+"""
)


Directive = namedtuple("Directive", ("name", "args", "context", "block"))


def directives(content):
    context, words = [], []
    position = 0
    for token in TOKEN.finditer(content):
        if token.start() != position:
            raise ValueError("Nginx 설정 구문을 해석하지 못했습니다.")
        position = token.end()
        value = token[0]
        if not value.strip() or value.startswith("#"):
            continue
        if value == "}" and context and not words:
            context.pop()
        elif value in (";", "{") and words:
            yield Directive(words[0], tuple(words[1:]), tuple(context), value == "{")
            if value == "{":
                context.append(words[0])
            words.clear()
        elif value in (";", "{", "}"):
            raise ValueError("Nginx 설정 블록이 올바르지 않습니다.")
        else:
            words.append(value.strip("\"'"))
    if position != len(content) or context or words:
        raise ValueError("Nginx 설정을 끝까지 읽지 못했습니다.")


def configuration():
    start = command("systemctl", "show", "-p", "ExecStart", "--value", "nginx.service")
    # Debian-family units use -g for these process flags.
    start = re.sub(r"(?:^|\s)-g\s+[\x22\x27]?daemon on;\s+master_process on;[\x22\x27]?", " ", start)
    if not start.strip() or re.search(r"(?:^|\s)-(?:c|p|g|e)", start):
        raise ValueError("Nginx 서비스의 기본 설정 경로를 확인하지 못했습니다.")

    def expand(path, inherited=(), parents=()):
        resolved = path.resolve(strict=True)
        if resolved in parents or len(parents) >= 64 or not resolved.is_file():
            raise ValueError("Nginx include 구조를 해석하지 못했습니다.")
        for item in directives(resolved.read_text(encoding="utf-8")):
            context = inherited + item.context
            if {"map", "geo", "types", "split_clients"}.intersection(context):
                continue
            if item.name != "include":
                yield Directive(item.name, item.args, context, item.block)
                continue
            if len(item.args) != 1 or "\\" in item.args[0]:
                raise ValueError("Nginx include 경로를 확인하지 못했습니다.")
            pattern = str(MAIN.parent / item.args[0])
            included = sorted(glob.glob(pattern)) if glob.has_magic(pattern) else [pattern]
            for candidate in included:
                yield from expand(Path(candidate), context, (*parents, resolved))

    items = tuple(expand(MAIN))
    if not any(item.name == "server" and item.block and item.context == ("http",) for item in items):
        raise ValueError("Nginx HTTP 가상 호스트를 확인하지 못했습니다.")
    return items

import errno
import grp
import os
import pwd
import shlex
import stat


def check():
    items = configuration()
    version = subprocess.run(["/usr/sbin/nginx", "-V"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=3)
    if version.returncode:
        return "unknown", "Nginx 기본 로그 경로를 확인하지 못했습니다."
    arguments = shlex.split(version.stderr.partition("configure arguments:")[2])
    options = dict(arg.split("=", 1) for arg in arguments if "=" in arg)
    paths = set()
    unresolved = False
    for name, option in (("access_log", "--http-log-path"), ("error_log", "--error-log-path")):
        settings = [item for item in items if item.name == name]
        default_context = ("http",) if name == "access_log" else ()
        destinations = {item.args[0] for item in settings}
        if not any(item.context == default_context for item in settings):
            destinations.add(options.get(option, ""))
        for destination in destinations:
            if destination == "off" and name == "access_log":
                continue
            path = Path(destination)
            if not path.is_absolute() or "$" in destination:
                unresolved = True
            else:
                paths.add(path)

    targets = set()
    for path in paths:
        try:
            resolved = path.resolve(strict=True)
            targets.update(((resolved, False), (resolved.parent, True), (path.parent.resolve(), True)))
            rotated = re.compile(re.escape(resolved.name) + r"(?:\.\d+|-\d{8})(?:\.(?:gz|xz|zst|bz2))?")
            targets.update((item, False) for item in resolved.parent.iterdir() if rotated.fullmatch(item.name))
        except OSError:
            unresolved = True

    verified = 0
    for path, directory in sorted(targets):
        try:
            info = path.stat()
            if not (stat.S_ISDIR(info.st_mode) if directory else stat.S_ISREG(info.st_mode)):
                unresolved = True
                continue
            mode = stat.S_IMODE(info.st_mode)
            if mode & 0o007:
                return "fail", f"{path} 권한 {mode:04o}. 기타 사용자 접근 비트가 설정되어 있습니다."
            try:
                os.getxattr(path, "system.posix_acl_access")
            except OSError as exc:
                if exc.errno not in (errno.ENODATA, errno.ENOTSUP):
                    unresolved = True
            else:
                unresolved = True
            try:
                if pwd.getpwuid(info.st_uid).pw_name not in {"root", "nginx", "www-data"}:
                    unresolved = True
                if mode & 0o070 and grp.getgrgid(info.st_gid).gr_name not in {"root", "adm", "nginx", "www-data"}:
                    unresolved = True
            except KeyError:
                unresolved = True
            verified += 1
        except OSError:
            unresolved = True
    if unresolved or not verified:
        return "unknown", f"로그 파일·디렉터리 {verified}개 확인. 추가 로그 경로나 접근 그룹·ACL을 확인해야 합니다."
    return "pass", f"로그 파일·디렉터리 {verified}개에 기타 사용자 접근 권한 및 확장 ACL 없음"

def command(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=4, check=False)
    if result.returncode:
        raise ValueError(f"{args[0]} 실행 결과를 확인하지 못했습니다.")
    return result.stdout


def report():
    try:
        status, evidence = check()
    except ValueError as exc:
        status, evidence = "unknown", str(exc)
    except (OSError, subprocess.SubprocessError):
        status, evidence = "unknown", "실행 상태나 파일을 읽지 못했습니다."
    print(json.dumps({"schema_version": 1, "code": CODE,
                      "status": "pass" if status == "pass" else "fail",
                      "evidence": evidence[:1024]}, ensure_ascii=False))
    return {"pass": 0, "fail": 1, "unknown": 2}[status]


sys.exit(report())
PY
