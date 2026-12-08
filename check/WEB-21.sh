#!/usr/bin/env bash
# /check/WEB-21.sh
# WEB-21 HTTP 리디렉션
#
# HTTPS를 대상으로 하는 return과 rewrite 지시자를 집계한다.
# [양호] 공개 HTTP 요청이 정책에 따라 HTTPS로 전환됨
# [수동 확인] 공개 HTTP 응답, 로드밸런서 설정 및 예외 경로의 리디렉션을 확인한다.
# [기준] 2026 KISA 상세가이드 334쪽
# [실행] sudo bash check/WEB-21.sh (읽기 전용)
# [종료 코드] 2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-21"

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


def collect_evidence():
    items = http_directives()
    redirect_codes = {"301", "302", "303", "307", "308"}
    returns = [item for item in items if item.name == "return" and len(item.args) == 2
               and item.args[0] in redirect_codes and item.args[1].lower().startswith("https://")]
    rewrites = sum(item.name == "rewrite" and len(item.args) >= 2
                   and item.args[1].lower().startswith("https://") for item in items)
    server_returns = sum(item.context == ("http", "server") for item in returns)
    return (f"HTTPS return 리디렉션 {len(returns)}건(서버 블록 직접 지정 {server_returns}건), "
            f"HTTPS rewrite {rewrites}건. 공개 HTTP 진입점의 응답과 예외 경로를 확인하세요.")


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
