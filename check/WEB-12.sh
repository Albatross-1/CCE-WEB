#!/usr/bin/env bash
# Standalone, read-only CCE check. Exit 0/pass, 1/fail, 2/manual.
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-12"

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

def check():
    items = configuration()
    settings = [item for item in items if item.name == "disable_symlinks"]
    if not settings:
        return "fail", "disable_symlinks 미설정. 기본값은 off입니다."
    if all(item.args == ("on",) for item in settings) and any(item.context == ("http",) for item in settings):
        return "pass", "http 범위 disable_symlinks on, 하위 범위의 완화 설정 없음"
    if all(item.args == ("off",) for item in settings):
        return "fail", "disable_symlinks가 설정된 모든 범위에서 off입니다."
    return "unknown", "가상 호스트별 상속 또는 일부 경로에만 적용되는 링크 제한을 확인해야 합니다."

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
