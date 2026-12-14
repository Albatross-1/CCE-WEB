#!/usr/bin/env python3
"""Shared CCE DBMS/WEB fix runner. File changes are backed up and verified before rollback."""
import datetime
import glob
import hashlib
import json
import os
import re
import secrets
import shutil
import stat
import subprocess
import sys
import tempfile
from pathlib import Path

CONTRACT_VERSION = 2
CHECK_ROOT = Path(__file__).resolve().parent.parent / "check"
DEFAULT_BACKUP_ROOT = Path("/var/backups/kisa")
LOCK_PATH = Path("/run/lock/cce-fix.lock")
NGINX_MAIN = Path("/etc/nginx/nginx.conf")
NGINX_ROOT = Path("/etc/nginx")
TOKEN = re.compile(
    r"""\s+|\#[^\n]*|'(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*"|[;{}]|"""
    r"""(?:\\.|\$\{[a-zA-Z0-9_]+\}|[^\s;{}'"\\#])+"""
)


class FixError(Exception):
    pass


def fingerprint(path):
    path = Path(path)
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise FixError(f"일반 단일 링크 파일만 조치할 수 있습니다: {path}")
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    try:
        xattrs = {key: os.getxattr(path, key).hex() for key in os.listxattr(path)}
    except OSError as exc:
        raise FixError(f"확장 파일 속성을 읽지 못했습니다: {path}") from exc
    return {"sha256": digest, "uid": info.st_uid, "gid": info.st_gid,
            "mode": stat.S_IMODE(info.st_mode), "xattrs": xattrs}


def run_check(code):
    path = CHECK_ROOT / f"{code}.sh"
    if not path.is_file():
        return None, None
    try:
        result = subprocess.run(["bash", str(path)], stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, universal_newlines=True, timeout=90,
                                check=False, env=os.environ.copy())
    except (OSError, subprocess.SubprocessError) as exc:
        return {"code": code, "status": "unknown", "evidence": str(exc)}, 2
    try:
        value = json.loads(result.stdout)
    except (ValueError, TypeError):
        return {"code": code, "status": "unknown", "evidence": "점검 JSON을 읽지 못했습니다."}, 2
    if value.get("code") != code or result.returncode not in (0, 1, 2):
        return {"code": code, "status": "unknown", "evidence": "점검 결과 코드가 일치하지 않습니다."}, 2
    value["assessment"] = "automatic" if result.returncode in (0, 1) else "manual"
    if result.returncode == 2:
        value["status"] = "unknown"
    return value, result.returncode


def parse_nginx(text):
    context, words, output = [], [], []
    position = 0
    for token in TOKEN.finditer(text):
        if token.start() != position:
            raise FixError("Nginx 설정 구문을 해석하지 못했습니다.")
        position = token.end()
        value = token.group(0)
        if not value.strip() or value.startswith("#"):
            continue
        if value == "}" and context and not words:
            context.pop()
        elif value in (";", "{") and words:
            output.append({"name": words[0][0], "args": tuple(item[0] for item in words[1:]),
                           "context": tuple(context), "block": value == "{",
                           "start": words[0][1], "end": token.end()})
            if value == "{":
                context.append(words[0][0])
            words.clear()
        elif value in (";", "{", "}"):
            raise FixError("Nginx 설정 블록이 올바르지 않습니다.")
        else:
            words.append((value.strip("\"'"), token.start()))
    if position != len(text) or context or words:
        raise FixError("Nginx 설정을 끝까지 읽지 못했습니다.")
    return output


def nginx_documents():
    root = NGINX_ROOT.resolve(strict=True)
    documents = {}
    active = set()

    def expand(path, inherited=(), parents=()):
        resolved = path.resolve(strict=True)
        if os.path.commonpath((str(root), str(resolved))) != str(root):
            raise FixError(f"Nginx 설정 include가 /etc/nginx 밖을 가리킵니다: {resolved}")
        if resolved in parents or len(parents) >= 64 or not resolved.is_file():
            raise FixError("Nginx include 구조를 해석하지 못했습니다.")
        if resolved not in documents:
            try:
                text = resolved.read_text(encoding="utf-8")
            except (OSError, UnicodeError) as exc:
                raise FixError(f"Nginx 설정을 읽지 못했습니다: {resolved}") from exc
            documents[resolved] = {"text": text, "directives": []}
            documents[resolved]["directives"] = parse_nginx(text)
        for item in documents[resolved]["directives"]:
            context = tuple(inherited) + item["context"]
            if {"map", "geo", "types", "split_clients"}.intersection(context):
                continue
            if item["name"] != "include":
                active.add((resolved, item["start"], item["end"], item["name"], item["args"], context, item["block"]))
                continue
            if len(item["args"]) != 1 or "\\" in item["args"][0]:
                raise FixError("Nginx include 경로를 확인하지 못했습니다.")
            pattern = str(NGINX_MAIN.parent / item["args"][0])
            included = sorted(glob.glob(pattern)) if glob.has_magic(pattern) else [pattern]
            for candidate in included:
                expand(Path(candidate), context, (*parents, resolved))

    expand(NGINX_MAIN)
    return documents, sorted(active, key=lambda item: (str(item[0]), item[1]))


def nginx_plan(code):
    documents, directives = nginx_documents()
    if not any(item[3] == "server" and item[6] and item[5] == ("http",)
               for item in directives):
        raise FixError("Nginx HTTP 가상 호스트를 확인하지 못했습니다.")
    names = {
        "WEB-04": {"autoindex"},
        "WEB-16": {"server_tokens"},
        "WEB-18": {"dav_methods", "dav_ext_methods"},
        "WEB-19": {"ssi"},
    }[code]
    planned = {path: [] for path in documents}
    for path, start, end, name, args, context, block in directives:
        if name in names and args != ("off",):
            planned[path].append((start, end, f"{name} off;"))
    if code == "WEB-16":
        global_off = any(name == "server_tokens" and args == ("off",) and context == ("http",)
                         for _, _, _, name, args, context, _ in directives)
        if not global_off:
            blocks = [item for item in directives if item[3] == "http" and item[6] and not item[5]]
            if len(blocks) != 1:
                raise FixError("전역 http 블록을 하나로 특정하지 못했습니다.")
            path, start, end, _, _, _, _ = blocks[0]
            planned[path].append((end, end, "\n    server_tokens off;"))
    result = {}
    for path, edits in planned.items():
        if not edits:
            continue
        text = documents[path]["text"]
        for start, end, replacement in sorted(edits, key=lambda item: item[0], reverse=True):
            text = text[:start] + replacement + text[end:]
        if text != documents[path]["text"]:
            result[path] = text.encode("utf-8")
    return result


def private_directory(path, create=False):
    path = Path(path)
    if create:
        path.mkdir(parents=True, mode=0o700, exist_ok=True)
    info = path.lstat()
    if not stat.S_ISDIR(info.st_mode) or stat.S_ISLNK(info.st_mode):
        raise FixError(f"백업 경로는 일반 디렉터리여야 합니다: {path}")
    if info.st_uid != 0 or stat.S_IMODE(info.st_mode) & 0o077:
        raise FixError(f"백업 디렉터리는 root 소유 0700 권한이어야 합니다: {path}")


def backup_plan(code, backup_root, changes):
    root = Path(backup_root)
    if not root.is_absolute() or root == Path("/"):
        raise FixError("절대 백업 경로를 지정하세요.")
    if not root.exists():
        root.mkdir(parents=True, mode=0o700, exist_ok=True)
    if root.resolve(strict=True) != root:
        raise FixError("백업 경로에 심볼릭 링크를 사용할 수 없습니다.")
    private_directory(root)
    code_root = root / code
    code_root.mkdir(mode=0o700, exist_ok=True)
    private_directory(code_root)
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    backup_id = stamp + "." + secrets.token_hex(4)
    destination = code_root / backup_id
    destination.mkdir(mode=0o700)
    private_directory(destination)
    records = []
    try:
        for index, (path, desired) in enumerate(sorted(changes.items(), key=lambda pair: str(pair[0]))):
            path = Path(path)
            old = fingerprint(path)
            snapshot = destination / f"{index:04d}.snapshot"
            shutil.copy2(path, snapshot, follow_symlinks=False)
            os.chown(snapshot, 0, 0)
            os.chmod(snapshot, 0o600)
            records.append({"path": str(path), "snapshot": snapshot.name, "before": old,
                            "after_sha256": hashlib.sha256(desired).hexdigest()})
        manifest = {"schema_version": 1, "contract_version": CONTRACT_VERSION,
                    "code": code, "backup_id": backup_id, "records": records}
        manifest_path = destination / "manifest.json"
        with manifest_path.open("x", encoding="utf-8") as stream:
            json.dump(manifest, stream, ensure_ascii=False, sort_keys=True)
            stream.flush()
            os.fsync(stream.fileno())
        os.chmod(manifest_path, 0o600)
        return backup_id, destination, manifest
    except Exception:
        shutil.rmtree(destination, ignore_errors=True)
        raise


def write_atomic(path, data, metadata):
    path = Path(path)
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise FixError(f"일반 단일 링크 파일만 교체할 수 있습니다: {path}")
    fd, name = tempfile.mkstemp(prefix=".cce-fix-", dir=str(path.parent))
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.chown(name, metadata["uid"], metadata["gid"])
        os.chmod(name, metadata["mode"])
        for key, value in metadata.get("xattrs", {}).items():
            os.setxattr(name, key, bytes.fromhex(value))
        os.replace(name, path)
        if shutil.which("restorecon"):
            subprocess.run(["restorecon", str(path)], stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL, check=False)
    finally:
        try:
            os.unlink(name)
        except FileNotFoundError:
            pass


def read_manifest(backup, code):
    if backup.resolve(strict=True) != backup:
        raise FixError("백업 경로에 심볼릭 링크를 사용할 수 없습니다.")
    private_directory(backup)
    manifest_path = backup / "manifest.json"
    info = manifest_path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_uid != 0 or stat.S_IMODE(info.st_mode) & 0o077:
        raise FixError("유효한 root 전용 백업 명세가 아닙니다.")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("code") != code or manifest.get("contract_version") != CONTRACT_VERSION:
        raise FixError("백업 항목 또는 계약 버전이 일치하지 않습니다.")
    return manifest


def restore_backup(backup, code, automatic=False):
    manifest = read_manifest(backup, code)
    checked = []
    for record in manifest["records"]:
        path = Path(record["path"])
        root = NGINX_ROOT.resolve(strict=True)
        if os.path.commonpath((str(root), str(path.resolve(strict=True)))) != str(root):
            raise FixError(f"백업 대상이 Nginx 설정 디렉터리 밖에 있습니다: {path}")
        current = fingerprint(path)
        before = record["before"]
        is_after = (current["sha256"] == record["after_sha256"] and
                    current["uid"] == before["uid"] and current["gid"] == before["gid"] and
                    current["mode"] == before["mode"] and current["xattrs"] == before["xattrs"])
        allowed = (current == before or is_after) if automatic else is_after
        if not allowed:
            raise FixError(f"백업 후 대상 설정이 달라져 복구를 중단했습니다: {path}")
        snapshot = backup / record["snapshot"]
        snapshot_info = snapshot.lstat()
        if (not stat.S_ISREG(snapshot_info.st_mode) or snapshot_info.st_uid != 0 or
                stat.S_IMODE(snapshot_info.st_mode) & 0o077 or snapshot_info.st_nlink != 1):
            raise FixError(f"백업 사본 권한 또는 유형이 올바르지 않습니다: {snapshot.name}")
        if hashlib.sha256(snapshot.read_bytes()).hexdigest() != before["sha256"]:
            raise FixError(f"백업 사본 검증에 실패했습니다: {snapshot.name}")
        checked.append((path, snapshot, before))
    for path, snapshot, metadata in reversed(checked):
        write_atomic(path, snapshot.read_bytes(), metadata)
    return [str(path) for path, _, _ in checked]


def nginx_validate_reload():
    binary = shutil.which("nginx")
    if not binary:
        raise FixError("nginx 실행 파일을 찾지 못했습니다.")
    result = subprocess.run([binary, "-t"], stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, universal_newlines=True,
                            timeout=20, check=False)
    if result.returncode:
        raise FixError("nginx -t 검증에 실패했습니다. 설정을 다시 확인하세요.")
    result = subprocess.run(["systemctl", "reload", "nginx.service"], stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, universal_newlines=True,
                            timeout=30, check=False)
    if result.returncode:
        raise FixError("Nginx 설정은 유효하지만 서비스를 reload하지 못했습니다.")


def emit(value, rc=0):
    print(json.dumps(value, ensure_ascii=False, separators=(",", ":")))
    return rc


def add_remediation_guide(code, metadata, action_mode):
    path = Path(__file__).resolve().parent / "remediation_guides.json"
    try:
        catalog = json.loads(path.read_text(encoding="utf-8"))
        common = catalog["common_resolution_steps"]
        control = catalog["controls"][code]
        problem = (metadata.get("problem") or metadata.get("description") or
                   "점검 항목에서 확인할 위험을 설명합니다.")
        impact = (metadata.get("impact") or
                  "서비스별 영향은 대상 환경과 애플리케이션 의존성을 확인하세요.")
        resolution = control["resolution_steps"]
        verification = control["verification_steps"]
    except (OSError, ValueError, KeyError, TypeError) as exc:
        raise FixError(f"{code} 해결 안내를 읽지 못했습니다.") from exc
    if not all(isinstance(items, list) and items and
               all(isinstance(item, str) and item.strip() for item in items)
               for items in (common, resolution, verification)) or \
            not all(isinstance(item, str) and item.strip()
                    for item in (problem, impact)):
        raise FixError(f"{code} 해결 안내 형식이 올바르지 않습니다.")
    result = dict(metadata)
    result["problem"] = problem
    result["impact"] = impact
    execution_guidance = ("자동 조치 항목입니다. `--dry-run`에서 대상과 계획을 검토한 뒤, command_template에 표시된 동의 조건을 충족할 때만 적용합니다."
                          if action_mode == "auto" else
                          "수동 조치 항목입니다. `--apply`도 시스템을 변경하지 않으며, 아래 해결 단계를 담당자가 검토·적용해야 합니다.")
    result["resolution_steps"] = common + [execution_guidance] + resolution
    result["verification_steps"] = [
        f"조치 후 `sudo bash check/{code}.sh`를 재실행하고 결과와 종료 코드를 확인합니다. 자동 판정이 지원되지 않는 항목은 운영 증적도 검토합니다.",
        *verification,
    ]
    return result


def remediation_fields(metadata):
    return {"resolution_steps": metadata["resolution_steps"],
            "verification_steps": metadata["verification_steps"]}


def acquire_lock():
    LOCK_PATH.parent.mkdir(parents=True, exist_ok=True)
    stream = LOCK_PATH.open("a+")
    try:
        import fcntl
        fcntl.flock(stream.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
    except (ImportError, BlockingIOError, OSError) as exc:
        stream.close()
        raise FixError("다른 CCE 조치가 진행 중이거나 전역 잠금을 얻지 못했습니다.") from exc
    return stream


def main(argv):
    if len(argv) < 6 or argv[0] != "run":
        return emit({"contract_version": CONTRACT_VERSION, "outcome": "error",
                     "reason": "invalid_request", "messages": ["잘못된 실행 요청입니다."]}, 2)
    _, code, title, mode, raw_metadata, script, *args = argv
    try:
        metadata = json.loads(raw_metadata)
        metadata = add_remediation_guide(code, metadata, mode)
    except ValueError:
        return emit({"contract_version": CONTRACT_VERSION, "code": code,
                     "outcome": "error", "reason": "invalid_metadata"}, 3)
    except FixError as exc:
        return emit({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "outcome": "error", "reason": "guide_unavailable",
                     "messages": [str(exc)]}, 3)
    if len(args) == 1 and args[0] == "--describe":
        consent = metadata.get("consent_flag")
        command = ["sudo", "bash", f"fix/{script}", "--apply"]
        rollback_command = ["sudo", "bash", f"fix/{script}", "--rollback",
                            "--backup-id", "<backup_id>"]
        if consent:
            command.append(consent)
        if mode == "guide_only":
            # Manual steps depend on application and deployment context. Do not
            # present this guide command as an executable remediation or rollback.
            command = []
            rollback_command = []
        return emit({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, **metadata,
                     "guide_only": mode == "guide_only",
                     "requires_consent": consent is not None,
                     "command_template": command,
                     "rollback_command": rollback_command})
    if args == ["--contract-version"]:
        print(str(CONTRACT_VERSION))
        return 0
    operation = "dry-run"
    requested_mode = None
    backup_id = None
    backup_root = os.environ.get("BACKUP_ROOT", str(DEFAULT_BACKUP_ROOT))
    consent = False
    policy_json = "{}"
    index = 0
    while index < len(args):
        option = args[index]
        if option in ("--dry-run", "--apply", "--rollback"):
            if requested_mode is not None:
                raise FixError("실행 모드는 하나만 지정하세요.")
            requested_mode = option[2:]
            operation = option[2:]
        elif option == "--backup-id" and index + 1 < len(args):
            backup_id = args[index + 1]
            index += 2
            continue
        elif option == "--backup-root" and index + 1 < len(args):
            backup_root = args[index + 1]
            index += 2
            continue
        elif option == "--policy-json" and index + 1 < len(args):
            policy_json = args[index + 1]
            index += 2
            continue
        elif option == "--accept-access-impact":
            consent = True
        else:
            raise FixError(f"알 수 없는 옵션입니다: {option}")
        index += 1
    try:
        policy = json.loads(policy_json)
        if not isinstance(policy, dict):
            raise ValueError
    except ValueError as exc:
        raise FixError("--policy-json에는 JSON 객체를 지정하세요.") from exc
    if policy:
        raise FixError("이 항목은 --policy-json 값을 지원하지 않습니다.")
    if mode == "guide_only":
        if operation == "rollback":
            raise FixError("수동 안내 항목에는 자동 롤백이 없습니다.")
        before, _ = run_check(code) if metadata.get("check_available") else (None, None)
        messages = []
        for message in [metadata.get("problem", ""), metadata.get("impact", ""),
                        metadata.get("description", ""), *metadata.get("guide", []),
                        *metadata["resolution_steps"], *metadata["verification_steps"]]:
            if message and message not in messages:
                messages.append(message)
        value = {"schema_version": 1, "contract_version": CONTRACT_VERSION,
                 "code": code, "title": title, "operation": operation,
                 "outcome": "manual_required" if operation == "apply" else "guide",
                 "reason": "manual_action_required", "backup_id": None,
                 "before": before, "after": None, "rollback": "not_available",
                 "changed": False, "problem": metadata["problem"],
                 "impact": metadata["impact"], "messages": messages,
                 "resolution_steps": metadata["resolution_steps"],
                 "verification_steps": metadata["verification_steps"],
                 "platform_commands": metadata.get("platform_commands", [])}
        return emit(value, 2 if operation == "apply" else 0)
    if mode != "auto" or code not in {"WEB-04", "WEB-16", "WEB-18", "WEB-19"}:
        raise FixError("알 수 없는 조치 모드입니다.")
    if operation == "apply" and metadata.get("consent_flag") and not consent:
        raise FixError(f"{metadata['consent_flag']} 동의가 필요합니다.")
    if operation == "rollback":
        if not backup_id or not re.fullmatch(r"[0-9]{8}T[0-9]{6}Z\.[a-f0-9]{8}", backup_id):
            raise FixError("유효한 --backup-id가 필요합니다.")
    elif backup_id:
        raise FixError("--backup-id는 롤백에만 사용합니다.")
    if operation in ("apply", "rollback") and os.geteuid() != 0:
        raise FixError("sudo로 실행하세요.")
    if operation in ("apply", "rollback") and not sys.platform.startswith("linux"):
        raise FixError("Linux 전용 스크립트입니다.")
    check_path = CHECK_ROOT / f"{code}.sh"
    if not check_path.is_file():
        raise FixError(f"점검 스크립트가 없어 자동 적용할 수 없습니다: {check_path.name}")
    before, before_rc = run_check(code)
    if operation == "rollback":
        backup = Path(backup_root) / code / backup_id
        lock_stream = acquire_lock()
        try:
            changed = restore_backup(backup, code)
            nginx_validate_reload()
            after, after_rc = run_check(code)
        finally:
            lock_stream.close()
        value = {"schema_version": 1, "contract_version": CONTRACT_VERSION,
                 "code": code, "title": title, "operation": operation,
                 "outcome": "rolled_back", "reason": "rollback_completed",
                 "backup_id": backup_id, "before": before, "after": after,
                 "rollback": "restored", "changed": True,
                 "messages": ["원래 Nginx 설정을 복구했습니다."], "changes": changed,
                 **remediation_fields(metadata)}
        return emit(value, 0)
    if before_rc == 0:
        return emit({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, "operation": operation,
                     "outcome": "already_compliant", "reason": "check_passed",
                     "backup_id": None, "before": before, "after": before,
                     "rollback": "not_requested", "changed": False,
                     "messages": ["점검 결과 이미 기준을 충족합니다."],
                     **remediation_fields(metadata)})
    if before_rc != 1:
        return emit({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, "operation": operation,
                     "outcome": "blocked", "reason": "check_not_automatic",
                     "backup_id": None, "before": before, "after": None,
                     "rollback": "not_requested", "changed": False,
                     "messages": ["점검 결과가 자동 판정이 아니어서 변경을 보류했습니다. 먼저 before.evidence에 표시된 서비스·기준값 문제를 해결하세요."],
                     **remediation_fields(metadata)}, 2)
    changes = nginx_plan(code)
    if not changes:
        raise FixError("점검 실패 원인에 대응하는 안전한 자동 변경을 찾지 못했습니다.")
    change_names = sorted(str(path) for path in changes)
    if operation == "dry-run":
        return emit({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, "operation": operation,
                     "outcome": "would_change", "reason": "preview_completed",
                     "backup_id": None, "before": before, "after": None,
                     "rollback": "not_requested", "changed": False,
                     "messages": ["변경 예정인 Nginx 설정을 표시합니다."],
                     "changes": change_names, **remediation_fields(metadata)})
    lock_stream = acquire_lock()
    try:
        backup_id, backup, manifest = backup_plan(code, backup_root, changes)
    except Exception:
        lock_stream.close()
        raise
    try:
        for path, data in changes.items():
            record = next(item for item in manifest["records"] if item["path"] == str(path))
            if fingerprint(path) != record["before"]:
                raise FixError(f"미리보기 이후 설정이 변경되어 적용을 중단했습니다: {path}")
            write_atomic(path, data, record["before"])
        nginx_validate_reload()
        after, after_rc = run_check(code)
        if after_rc != 0:
            raise FixError("조치 후 재점검에서 기준을 충족하지 못했습니다.")
        value = {"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, "operation": operation,
                     "outcome": "applied", "reason": "recheck_passed",
                     "backup_id": backup_id, "before": before, "after": after,
                     "rollback": "available", "changed": True,
                     "messages": ["설정을 백업하고 적용한 뒤 재점검했습니다."],
                     "changes": change_names, **remediation_fields(metadata)}
        lock_stream.close()
        return emit(value)
    except Exception as exc:
        try:
            restored = restore_backup(backup, code, automatic=True)
            nginx_validate_reload()
            rollback = "restored"
            outcome = "rolled_back"
            rc = 1
        except Exception as restore_exc:
            restored = []
            rollback = "failed"
            outcome = "rollback_incomplete"
            rc = 3
            exc = FixError(f"{exc}; 자동 복구도 실패했습니다: {restore_exc}")
        after, _ = run_check(code)
        value = {"schema_version": 1, "contract_version": CONTRACT_VERSION,
                     "code": code, "title": title, "operation": operation,
                     "outcome": outcome, "reason": "apply_or_recheck_failed",
                     "backup_id": backup_id, "before": before, "after": after,
                     "rollback": rollback, "changed": rollback != "restored",
                     "messages": [str(exc)], "changes": restored,
                     **remediation_fields(metadata)}
        lock_stream.close()
        return emit(value, rc)


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except FixError as exc:
        print(json.dumps({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                          "operation": "rejected", "outcome": "rejected",
                          "reason": "invalid_request", "messages": [str(exc)]},
                         ensure_ascii=False, separators=(",", ":")))
        sys.exit(2)
    except Exception as exc:
        print(json.dumps({"schema_version": 1, "contract_version": CONTRACT_VERSION,
                          "operation": "error", "outcome": "error",
                          "reason": "execution_error", "messages": [str(exc)]},
                         ensure_ascii=False, separators=(",", ":")))
        sys.exit(3)
