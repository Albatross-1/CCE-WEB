"""Read the active default Nginx configuration and recursively expand includes."""
import glob
import os
import re
import shutil
import stat
import subprocess
from pathlib import Path

MAIN = Path("/etc/nginx/nginx.conf")
TOKEN = re.compile(
    r"""\s+|\#[^\n]*|'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|[;{}]|"""
    r"""(?:\\.|\$\{[a-zA-Z0-9_]+\}|[^\s;{}'"\\#])+"""
)


def private_file_mode(mode):
    """KISA WEB-03: no group/other permission bits (mode 0600 or stricter)."""
    return stat.S_IMODE(mode) & 0o077 == 0


def parse(text):
    stack, words, directives = [], [], []
    position = 0
    for token in TOKEN.finditer(text):
        if token.start() != position:
            raise ValueError("Nginx 설정 구문을 해석하지 못했습니다.")
        position = token.end()
        value = token.group(0)
        if not value.strip() or value.startswith("#"):
            continue
        if value == "}" and stack and not words:
            stack.pop()
        elif value in (";", "{") and words:
            name = words[0][0]
            args = tuple(item[0] for item in words[1:])
            directives.append({"name": name, "args": args,
                               "context": tuple(stack), "block": value == "{"})
            if value == "{":
                label = name
                if name == "location":
                    label = "location " + " ".join(args)
                stack.append(label)
            words.clear()
        elif value in (";", "{", "}"):
            raise ValueError("Nginx 설정 블록이 올바르지 않습니다.")
        else:
            words.append((value.strip("\"'"), token.start()))
    if position != len(text) or stack or words:
        raise ValueError("Nginx 설정을 끝까지 읽지 못했습니다.")
    return directives


def load_config():
    result = subprocess.run(["nginx", "-t"], stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, universal_newlines=True,
                            timeout=20, check=False)
    if result.returncode:
        raise ValueError("nginx -t 설정 검증에 실패했습니다.")
    root = MAIN.parent.resolve(strict=True)
    files = {}
    expanded = []

    def expand(path, inherited=(), parents=()):
        resolved = path.resolve(strict=True)
        if os.path.commonpath((str(root), str(resolved))) != str(root):
            raise ValueError("Nginx include가 /etc/nginx 밖을 가리킵니다.")
        if resolved in parents or len(parents) >= 64 or not resolved.is_file():
            raise ValueError("Nginx include 구조를 해석하지 못했습니다.")
        if resolved not in files:
            files[resolved] = parse(resolved.read_text(encoding="utf-8"))
        for item in files[resolved]:
            context = tuple(inherited) + item["context"]
            if {"map", "geo", "types", "split_clients"}.intersection(context):
                continue
            if item["name"] == "include":
                if len(item["args"]) != 1 or "\\" in item["args"][0]:
                    raise ValueError("Nginx include 경로를 해석하지 못했습니다.")
                pattern = str(MAIN.parent / item["args"][0])
                children = sorted(glob.glob(pattern)) if glob.has_magic(pattern) else [pattern]
                for child in children:
                    expand(Path(child), context, (*parents, resolved))
            else:
                expanded.append({**item, "context": context, "source": str(resolved)})

    expand(MAIN)
    if not any(item["name"] == "server" and item["block"] and item["context"] == ("http",)
               for item in expanded):
        raise ValueError("Nginx HTTP 가상 호스트를 확인하지 못했습니다.")
    return expanded
