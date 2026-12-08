#!/usr/bin/env bash
# /check/WEB-05.sh
# WEB-05 지정하지 않은 CGI/ISAPI 실행 제한
#
# FastCGI 전달, 스크립트 파일 지정 및 일부 404 가드 설정 수를 집계한다.
# [양호] CGI를 사용하지 않거나 승인된 디렉터리에서만 CGI를 실행할 수 있음
# [수동 확인] 승인된 CGI 실행 경로와 실제 요청별 실행 범위는 운영 설정과 대조한다.
# [기준] 2026 KISA 상세가이드 283쪽
# [실행] sudo bash check/WEB-05.sh (읽기 전용)
# [종료 코드] 0=양호  1=취약  2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-05"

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

def collect_evidence():
    configuration_items = configuration()
    items = tuple(item for item in configuration_items if item.context[:1] == ("http",))
    rules = [item for item in items if item.name == "fastcgi_pass"]
    forwarding = {"proxy_pass", "grpc_pass", "uwsgi_pass", "scgi_pass", "memcached_pass"}
    delegated = any(item.name in forwarding for item in items)
    modules = any(item.name == "load_module" for item in configuration_items)
    if not rules and not delegated and not modules:
        return 0, "확인한 Nginx HTTP 설정에 FastCGI 전달, 백엔드 전달 또는 동적 모듈 선언이 없습니다."
    filenames = sum(item.name == "fastcgi_param" and item.args[:1] == ("SCRIPT_FILENAME",)
                    for item in items)
    guards = sum(item.name == "try_files" and bool(item.args) and item.args[-1] == "=404"
                 for item in items)
    return 2, (f"FastCGI 전달 {len(rules)}건, SCRIPT_FILENAME 지정 {filenames}건, "
            f"try_files의 404 종료 {guards}건. 전달 위치별 실행 허용 범위와 외부 CGI 연결을 확인하세요.")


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
                      "status": "pass" if verdict == 0 else "fail",
                      "evidence": evidence[:1024]}, ensure_ascii=False))
    return verdict


sys.exit(report())
PY
