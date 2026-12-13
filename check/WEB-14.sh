#!/usr/bin/env bash
# /check/WEB-14.sh
# WEB-14 웹 서비스 경로 내 파일의 접근 통제
#
# 기본 설정과 절대 경로의 인증 파일을 읽지 않고 기타 사용자 권한 비트를 확인한다.
# [양호] 주요 설정 파일과 디렉터리에 불필요한 접근 권한이 없음
# [수동 확인] 포함 설정, 문서 경로, 소유자 및 ACL을 운영 정책과 대조한다.
# [기준] 2026 KISA 상세가이드 311쪽
# [실행] sudo bash check/WEB-14.sh (읽기 전용)
# [종료 코드] 0=양호  1=취약  2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-14"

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

def http_directives():
    return tuple(item for item in configuration() if item.context[:1] == ("http",))


def local_paths(items, names):
    values = {item.args[0] for item in items if item.name in names and len(item.args) == 1}
    absolute = {Path(value) for value in values if value.startswith("/") and "$" not in value}
    return absolute, len(values) - len(absolute)


def collect_evidence():
    items = http_directives()
    auth_files, unresolved = local_paths(items, {"auth_basic_user_file"})
    if MAIN.stat().st_mode & 0o002:
        return 1, "Nginx 기본 설정 파일에 기타 사용자 쓰기 권한이 부여되어 있습니다."
    targets = {MAIN, *auth_files}
    readable = []
    for target in targets:
        try:
            readable.append(target.stat().st_mode)
        except OSError:
            continue
    writable = sum(bool(mode & 0o002) for mode in readable)
    auth_readable = 0
    for target in auth_files:
        try:
            auth_readable += bool(target.stat().st_mode & 0o004)
        except OSError:
            continue
    return 2, (f"기본 설정·인증 파일 권한 확인 {len(readable)}/{len(targets)}개, 기타 사용자 쓰기 허용 {writable}개, "
            f"기타 사용자 읽기 가능 인증 파일 {auth_readable}개, 상대·변수 인증 경로 {unresolved}개. "
            "포함 설정 및 게시 경로의 소유자, ACL과 접근 정책을 추가 확인하세요.")


def command(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=4, check=False)
    if result.returncode:
        raise ValueError(f"{args[0]} 실행 결과를 확인하지 못했습니다.")
    return result.stdout


def report():
    verdict = 2
    try:
        verdict, evidence = collect_evidence()
    except ValueError as exc:
        evidence = str(exc)
    except (OSError, RuntimeError, subprocess.SubprocessError):
        evidence = "실행 상태나 파일을 읽지 못했습니다."
    print(json.dumps({"schema_version": 1, "code": CODE,
                      "status": "pass" if verdict == 0 else "fail" if verdict == 1 else "unknown",
                      "evidence": evidence[:1024]}, ensure_ascii=False))
    return verdict


sys.exit(report())
PY
