#!/usr/bin/env bash
# /check/WEB-24.sh
# WEB-24 별도의 업로드 경로 사용 및 권한 설정
#
# 요청 본문 임시 경로와 게시 경로의 관계 및 업로드 이름의 location을 확인한다.
# [양호] 업로드 파일은 별도 경로에 저장되고 일반 사용자의 접근이 제한됨
# [수동 확인] 앱의 최종 저장 위치, 소유 권한, 공개·실행 가능 여부를 확인한다.
# [기준] 2026 KISA 상세가이드 343쪽
# [실행] sudo bash check/WEB-24.sh (읽기 전용)
# [종료 코드] 2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-24"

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
    temporary, unresolved = local_paths(items, {"client_body_temp_path"})
    public_names = [item for item in items if item.name == "location" and
                    any(re.search(r"(?:^|/)uploads?(?:/|$)", arg, re.IGNORECASE) for arg in item.args)]
    public, _ = local_paths(items, {"root", "alias"})
    public_paths = [path.resolve() for path in public]
    exposed = sum(any(root == path or root in path.parents for root in public_paths)
                  for path in (entry.resolve() for entry in temporary))
    return (f"Nginx 본문 임시 저장 절대 경로 {len(temporary)}개, 상대·변수 경로 {unresolved}개, "
            f"게시 경로 안의 임시 저장 경로 {exposed}개, 업로드 이름의 location {len(public_names)}건. "
            "앱의 최종 저장 경로, 소유 권한 및 공개·실행 가능 여부를 확인하세요.")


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
