#!/usr/bin/env bash
# /check/WEB-06.sh
# WEB-06 웹 서비스 상위 디렉터리 접근 제한 설정
#
# 접근 제한 대상 디렉터리의 location에 기본 인증(auth_basic) 또는 접근 차단이 있는지 확인한다. (가이드 NGINX Step 1)
# [양호] 지정한 접근 제한 디렉터리마다 auth_basic, deny all 또는 403/404 반환이 적용됨
# [취약] 접근 제한 디렉터리에 인증·차단 설정이 없음
# [기준값] ALBATROSS_CCE_BASELINE의 "WEB-06": {"restricted_locations": ["/admin/"]}  # 빈 목록이면 제한 대상 없음으로 양호
#         기준값이 필요한데 없으면 판정을 보류하고 종료 코드 2를 반환한다.
# [기준] 2026 KISA 상세가이드 286쪽
# [실행] sudo bash check/WEB-06.sh (읽기 전용)
# [종료 코드] 0=양호  1=취약  2=기준값 미지정 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import glob
import json
import os
import pwd
import re
import subprocess
import sys
from collections import namedtuple
from pathlib import Path

CODE = "WEB-06"

MAIN = Path("/etc/nginx/nginx.conf")
TOKEN = re.compile(
    r"""\s+|\#[^\n]*|'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|[;{}]|"""
    r"""(?:\\.|\$\{[a-zA-Z0-9_]+\}|[^\s;{}'"\\#])+"""
)
DEFAULT_ROOTS = {Path("/usr/share/nginx/html"), Path("/var/www/html"), Path("/usr/local/nginx/html")}

# scope는 바깥 블록들의 (이름, 인자, 고유번호) 목록이고, uid는 블록 지시자 자신의 고유번호다.
Directive = namedtuple("Directive", ("name", "args", "context", "block", "scope", "uid"))


def directives(content, origin):
    stack, words = [], []
    position = 0
    for token in TOKEN.finditer(content):
        if token.start() != position:
            raise ValueError("Nginx 설정 구문을 해석하지 못했습니다.")
        position = token.end()
        value = token[0]
        if not value.strip() or value.startswith("#"):
            continue
        if value == "}" and stack and not words:
            stack.pop()
        elif value in (";", "{") and words:
            uid = (origin, token.start()) if value == "{" else None
            yield Directive(words[0], tuple(words[1:]), tuple(name for name, _, _ in stack),
                            value == "{", tuple(stack), uid)
            if value == "{":
                stack.append((words[0], tuple(words[1:]), uid))
            words.clear()
        elif value in (";", "{", "}"):
            raise ValueError("Nginx 설정 블록이 올바르지 않습니다.")
        else:
            words.append(value.strip("\"'"))
    if position != len(content) or stack or words:
        raise ValueError("Nginx 설정을 끝까지 읽지 못했습니다.")


def configuration():
    start = command("systemctl", "show", "-p", "ExecStart", "--value", "nginx.service")
    # Debian-family units use -g for these process flags.
    start = re.sub(r"(?:^|\s)-g\s+[\x22\x27]?daemon on;\s+master_process on;[\x22\x27]?", " ", start)
    if not start.strip() or re.search(r"(?:^|\s)-(?:c|p|g|e)", start):
        raise ValueError("Nginx 서비스의 기본 설정 경로를 확인하지 못했습니다.")

    def expand(path, context=(), scope=(), parents=()):
        resolved = path.resolve(strict=True)
        if resolved in parents or len(parents) >= 64 or not resolved.is_file():
            raise ValueError("Nginx include 구조를 해석하지 못했습니다.")
        for item in directives(resolved.read_text(encoding="utf-8"), str(resolved)):
            full = context + item.context
            if {"map", "geo", "types", "split_clients"}.intersection(full):
                continue
            if item.name != "include":
                yield item._replace(context=full, scope=scope + item.scope)
                continue
            if len(item.args) != 1 or "\\" in item.args[0]:
                raise ValueError("Nginx include 경로를 확인하지 못했습니다.")
            pattern = str(MAIN.parent / item.args[0])
            included = sorted(glob.glob(pattern)) if glob.has_magic(pattern) else [pattern]
            for candidate in included:
                yield from expand(Path(candidate), full, scope + item.scope, (*parents, resolved))

    items = tuple(expand(MAIN))
    if not any(item.name == "server" and item.block and item.context == ("http",) for item in items):
        raise ValueError("Nginx HTTP 가상 호스트를 확인하지 못했습니다.")
    return items


def http_directives():
    return tuple(item for item in configuration() if item.context[:1] == ("http",))


def servers(items):
    return [item for item in items if item.name == "server" and item.block and item.context == ("http",)]


def inside(item, block):
    return any(uid == block.uid for _, _, uid in item.scope)


def directly(item, uid):
    """item이 uid 블록 바로 안(하위 블록 아님)에 있는지 확인한다."""
    return bool(item.scope) and item.scope[-1][2] == uid


def effective(items, chain, name):
    """블록 체인(바깥→안쪽 uid 목록)에서 가장 안쪽에 직접 선언된 name 지시자를 돌려준다."""
    for uid in reversed(chain):
        found = [item for item in items if item.name == name and directly(item, uid)]
        if found:
            return found
    return []


def chain_of(block):
    return [uid for _, _, uid in block.scope] + [block.uid]


def server_label(items, server):
    names = [item.args for item in items if item.name == "server_name" and directly(item, server.uid)]
    listens = [item.args[0] for item in items if item.name == "listen" and directly(item, server.uid) and item.args]
    label = " ".join(names[0]) if names and names[0] else "이름 없음"
    return f"{label}({', '.join(listens) or '80'})"


def local_paths(items, names):
    values = {item.args[0] for item in items if item.name in names and len(item.args) == 1}
    absolute = {Path(value) for value in values if value.startswith("/") and "$" not in value}
    relative = {value for value in values if not value.startswith("/") and "$" not in value}
    dynamic = len(values) - len(absolute) - len(relative)
    # 상대 root는 Nginx 설치 prefix 기준이며 배포판 기본 prefix의 html이 기본 경로다.
    absolute |= {Path("/usr/share/nginx") / value for value in relative}
    return absolute, dynamic


def baseline():
    """mgmt가 ALBATROSS_CCE_BASELINE으로 넘긴 기준값 중 이 항목의 값을 읽는다."""
    try:
        data = json.loads(os.environ.get("ALBATROSS_CCE_BASELINE") or "{}")
    except ValueError:
        raise ValueError("ALBATROSS_CCE_BASELINE이 올바른 JSON이 아닙니다.") from None
    section = data.get(CODE) if isinstance(data, dict) else None
    return section if isinstance(section, dict) else {}


def names(section, key):
    value = section.get(key)
    if value is None:
        return None
    if not isinstance(value, list) or not all(isinstance(item, str) and item for item in value):
        raise ValueError(f"기준값 {CODE}.{key}는 문자열 목록이어야 합니다.")
    return set(value)


def listed(values, limit=10):
    values = sorted(str(value) for value in values)
    text = ", ".join(values[:limit]) or "없음"
    return text + (f" 외 {len(values) - limit}개" if len(values) > limit else "")


def missing(key):
    return f"기준값 {CODE}.{key}가 지정되지 않아 판정을 보류합니다."

def protected(items, block):
    for item in items:
        if not inside(item, block):
            continue
        if item.name == "auth_basic" and item.args and item.args[0] != "off":
            return True
        if item.name == "deny" and item.args == ("all",):
            return True
        if item.name == "return" and item.args[:1] in (("403",), ("404",)):
            return True
    return False


def collect_evidence():
    items = http_directives()
    targets = names(baseline(), "restricted_locations")
    basic = sum(item.name == "auth_basic" and item.args != ("off",) for item in items)
    if targets is None:
        return 2, f"기본 인증 설정 {basic}건. " + missing("restricted_locations")
    if not targets:
        return 0, "기준값에 접근 제한 디렉터리가 없습니다(제한 대상 없음)."
    blocks = [item for item in items if item.name == "location" and item.block]
    open_paths = []
    for target in sorted(targets):
        matched = [block for block in blocks if block.args and block.args[-1] == target]
        if not matched or not all(protected(items, block) for block in matched):
            open_paths.append(target if matched else f"{target}(location 없음)")
    if open_paths:
        return 1, f"인증·차단이 적용되지 않은 접근 제한 디렉터리 {len(open_paths)}개: {listed(open_paths)}"
    return 0, f"접근 제한 디렉터리 {len(targets)}개 모두 기본 인증 또는 차단이 적용되어 있습니다."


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
