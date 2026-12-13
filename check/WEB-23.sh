#!/usr/bin/env bash
# WEB-23 LDAP 알고리즘 적절하게 구성
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
CHECK_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 2
CCE_CHECK_DIR=$CHECK_DIR exec /usr/bin/python3 -I -B - <<'PY'
import json
import os
import sys
sys.path.insert(0, os.environ["CCE_CHECK_DIR"])
from nginx_config import load_config

CODE = "WEB-23"
LDAP_DIRECTIVES = {"ldap_server", "ldap_binddn", "ldap_binddn_passwd", "auth_ldap"}

def report():
    try:
        entries = [item for item in load_config() if item["name"].lower() in LDAP_DIRECTIVES]
        try:
            baseline = json.loads(os.environ.get("ALBATROSS_CCE_BASELINE") or "{}")
        except ValueError:
            raise ValueError("ALBATROSS_CCE_BASELINE이 올바른 JSON이 아닙니다.") from None
        section = baseline.get(CODE, {}) if isinstance(baseline, dict) else {}
        ldap_enabled = section.get("ldap_enabled") if isinstance(section, dict) else None
        if ldap_enabled is False and entries:
            status, reason, rc = "fail", "baseline_conflict", 1
            evidence = "기준값은 LDAP 미사용이지만 Nginx 설정에 LDAP 지시자가 있습니다. 기준값과 설정을 확인하세요."
        elif ldap_enabled is False:
            status, reason, rc = "not_applicable", "not_applicable", 0
            evidence = "승인된 WEB-23 기준값에서 웹 애플리케이션의 LDAP 미사용을 확인했습니다."
        else:
            status, reason, rc = "unknown", "manual_review_required", 2
            found = "있습니다" if entries else "Nginx 설정에서는 찾지 못했습니다"
            evidence = (f"{found}. WEB-23의 Tomcat LDAP digest 및 실제 애플리케이션 사용 여부는 "
                       "Tomcat 설정과 인증 서버에서 확인해야 합니다.")
    except (OSError, ValueError, TypeError) as exc:
        status, reason, rc, evidence = "unknown", "manual_review_required", 2, str(exc)[:1024]
    print(json.dumps({"schema_version": 1, "code": CODE, "status": status,
                      "reason_code": reason, "evidence": evidence}, ensure_ascii=False))
    return rc

sys.exit(report())
PY
