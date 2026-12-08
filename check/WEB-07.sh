#!/usr/bin/env bash
# /check/WEB-07.sh
# WEB-07 웹 서비스 경로 내 불필요한 파일 제거
#
# 명시된 절대 문서 경로에서 알려진 기본 배포 파일 이름의 존재를 확인한다.
# [양호] 공개 경로에 불필요한 기본 파일이나 디렉터리가 없음
# [수동 확인] 기본 문서 루트와 이름이 겹치는 정상 배포 파일은 배포 목록으로 확인한다.
# [기준] 2026 KISA 상세가이드 290쪽
# [실행] sudo bash check/WEB-07.sh (읽기 전용)
# [종료 코드] 2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-07"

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
    roots, unresolved = local_paths(http_directives(), {"root", "alias"})
    candidates = ("index.nginx-debian.html", "nginx-logo.png", "poweredby.png", "50x.html")
    hits = []
    for name in candidates:
        count = sum((root / name).is_file() for root in roots)
        if count:
            hits.append(f"{name} {count}개")
    matches = ", ".join(hits) or "없음"
    return (f"명시된 절대 경로 {len(roots)}개, 상대·변수 경로 {unresolved}개, 기본 파일 후보 {matches}. "
            "기본 문서 루트와 index.html을 포함한 실제 게시 파일을 배포 목록과 대조하세요.")


def command(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=4, check=False)
    if result.returncode:
        raise ValueError(f"{args[0]} 실행 결과를 확인하지 못했습니다.")
    return result.stdout


def report():
    try:
        evidence = collect_evidence()
    except ValueError as exc:
        evidence = str(exc)
    except (OSError, RuntimeError, subprocess.SubprocessError):
        evidence = "실행 상태나 파일을 읽지 못했습니다."
    print(json.dumps({"schema_version": 1, "code": CODE,
                      "status": "fail",
                      "evidence": evidence[:1024]}, ensure_ascii=False))
    return 2


sys.exit(report())
PY
