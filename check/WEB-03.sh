#!/usr/bin/env bash
# WEB-03 비밀번호 파일 권한 관리
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
CHECK_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 2
CCE_CHECK_DIR=$CHECK_DIR exec /usr/bin/python3 -I -B - <<'PY'
import json
import os
import stat
import sys
from pathlib import Path
sys.path.insert(0, os.environ["CCE_CHECK_DIR"])
from nginx_config import load_config, private_file_mode

CODE = "WEB-03"

def report():
    try:
        entries = [item for item in load_config() if item["name"] == "auth_basic_user_file"]
        try:
            baseline = json.loads(os.environ.get("ALBATROSS_CCE_BASELINE") or "{}")
        except ValueError:
            raise ValueError("ALBATROSS_CCE_BASELINE이 올바른 JSON이 아닙니다.") from None
        section = baseline.get(CODE, {}) if isinstance(baseline, dict) else {}
        app_files = section.get("password_files") if isinstance(section, dict) else None
        if app_files is not None and (not isinstance(app_files, list) or
                                      not all(isinstance(path, str) and path.startswith("/") and "$" not in path
                                              for path in app_files)):
            raise ValueError("WEB-03.password_files는 절대 경로 문자열 목록이어야 합니다.")
        inventory_complete = app_files is not None
        paths = set(app_files or [])
        unresolved = []
        failures = []
        for item in entries:
            if len(item["args"]) != 1 or "$" in item["args"][0]:
                unresolved.append("변수 경로")
                continue
            raw = item["args"][0]
            if not raw.startswith("/"):
                unresolved.append(raw)
                continue
            paths.add(raw)
        verified = 0
        for raw in sorted(paths):
            path = Path(raw)
            try:
                info = path.lstat()
                if not stat.S_ISREG(info.st_mode) or stat.S_ISLNK(info.st_mode):
                    failures.append(f"{path}: 일반 파일이 아님")
                    continue
                mode = stat.S_IMODE(info.st_mode)
                if not private_file_mode(mode):
                    failures.append(f"{path}: 권한 {mode:04o}, 허용 권한 0600 이하")
                verified += 1
            except OSError:
                unresolved.append(str(path))
        if failures:
            status, reason, rc = "fail", None, 1
            evidence = f"비밀번호 파일 권한 기준 미충족 {len(failures)}개: " + "; ".join(failures[:5])
        elif unresolved:
            status, reason, rc = "unknown", "manual_review_required", 2
            evidence = "비밀번호 파일 경로를 확인하지 못했습니다: " + ", ".join(unresolved[:5])
        elif not inventory_complete:
            status, reason, rc = "unknown", "baseline_required", 2
            evidence = (f"Nginx Basic Auth 파일 {verified}개는 확인했습니다. "
                       "Tomcat/JEUS 비밀번호 파일 전체 목록을 WEB-03.password_files에 지정해야 합니다.")
        elif not paths:
            status, reason, rc = "not_applicable", "not_applicable", 0
            evidence = "승인된 WEB-03 파일 목록이 비어 있고 Nginx Basic Auth 비밀번호 파일도 없습니다."
        else:
            status, reason, rc = "pass", None, 0
            evidence = f"승인된 비밀번호 파일 {verified}개의 권한이 0600 이하입니다."
    except (OSError, ValueError, KeyError) as exc:
        status, reason, rc, evidence = "unknown", "manual_review_required", 2, str(exc)[:1024]
    print(json.dumps({"schema_version": 1, "code": CODE, "status": status,
                      "reason_code": reason, "evidence": evidence}, ensure_ascii=False))
    return rc

sys.exit(report())
PY
