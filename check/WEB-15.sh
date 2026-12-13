#!/usr/bin/env bash
# WEB-15 웹 서비스의 불필요한 스크립트 매핑 제거
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
CHECK_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 2
CCE_CHECK_DIR=$CHECK_DIR exec /usr/bin/python3 -I -B - <<'PY'
import json
import os
import re
import sys
sys.path.insert(0, os.environ["CCE_CHECK_DIR"])
from nginx_config import load_config

CODE = "WEB-15"
HANDLERS = {"fastcgi_pass", "uwsgi_pass", "scgi_pass"}

def report():
    try:
        entries = [item for item in load_config() if item["name"] in HANDLERS]
        if not entries:
            status, reason, rc = "pass", "not_applicable", 0
            evidence = "Nginx 설정에 FastCGI/uWSGI/SCGI 스크립트 전달 설정이 없습니다."
        else:
            try:
                baseline = json.loads(os.environ.get("ALBATROSS_CCE_BASELINE") or "{}")
            except ValueError:
                raise ValueError("ALBATROSS_CCE_BASELINE이 올바른 JSON이 아닙니다.") from None
            section = baseline.get(CODE, {}) if isinstance(baseline, dict) else {}
            allowed = section.get("allowed_locations") if isinstance(section, dict) else None
            if allowed is None:
                status, reason, rc = "unknown", "baseline_required", 2
                evidence = (f"스크립트 전달 설정 {len(entries)}개가 있습니다. "
                           "ALBATROSS_CCE_BASELINE의 WEB-15.allowed_locations 기준이 필요합니다.")
            elif not isinstance(allowed, list) or not all(isinstance(item, str) and item for item in allowed):
                raise ValueError("WEB-15.allowed_locations는 location 표현식 문자열 목록이어야 합니다.")
            else:
                observed = []
                for item in entries:
                    location = next((ctx for ctx in reversed(item["context"])
                                     if ctx.startswith("location ")), None)
                    observed.append(location)
                if any(location is None or location not in set(allowed) for location in observed):
                    status, reason, rc = "fail", None, 1
                    evidence = f"허용 location 밖의 스크립트 전달 설정 {sum(loc is None or loc not in set(allowed) for loc in observed)}개"
                else:
                    status, reason, rc = "pass", None, 0
                    evidence = f"스크립트 전달 설정 {len(entries)}개가 허용 location 안에 있습니다."
    except (OSError, ValueError) as exc:
        status, reason, rc, evidence = "unknown", "manual_review_required", 2, str(exc)[:1024]
    print(json.dumps({"schema_version": 1, "code": CODE, "status": status,
                      "reason_code": reason, "evidence": evidence}, ensure_ascii=False))
    return rc

sys.exit(report())
PY
