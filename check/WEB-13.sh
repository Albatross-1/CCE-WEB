#!/usr/bin/env bash
# WEB-13 웹 서비스 설정 파일 노출 제한
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
CHECK_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 2
CCE_CHECK_DIR=$CHECK_DIR exec /usr/bin/python3 -I -B - <<'PY'
import json
import os
import re
import sys
from pathlib import Path
sys.path.insert(0, os.environ["CCE_CHECK_DIR"])
from nginx_config import load_config

CODE = "WEB-13"
SENSITIVE = re.compile(r"(^\.env(?:\..*)?$|^\.ht(?:access|passwd)$|\.(?:conf|ini|sql|bak|old|orig|swp|log)$|^wp-config\.php$)", re.I)

def report():
    try:
        entries = [item for item in load_config() if item["name"] in {"root", "alias"}]
        roots, files, unresolved = set(), set(), []
        for item in entries:
            if not item["args"] or "$" in item["args"][0]:
                unresolved.append("변수 root/alias")
                continue
            raw = item["args"][0]
            if not raw.startswith("/"):
                unresolved.append(raw)
                continue
            path = Path(raw)
            try:
                resolved = path.resolve(strict=True)
            except OSError:
                unresolved.append(str(path))
                continue
            if resolved.is_file():
                files.add(resolved)
                continue
            if resolved == Path("/") or not resolved.is_dir():
                unresolved.append(str(resolved))
                continue
            roots.add(resolved)
        leaked = [str(path) for path in files if SENSITIVE.search(path.name)]
        scanned = len(files)
        for root in roots:
            for directory, names, files in os.walk(root, followlinks=False):
                names[:] = [name for name in names if name not in {".git", "node_modules"}]
                for name in files:
                    scanned += 1
                    if SENSITIVE.search(name):
                        leaked.append(str(Path(directory) / name))
                    if scanned > 100000:
                        unresolved.append("문서 경로 파일 수가 점검 한도를 초과함")
                        break
                if scanned > 100000:
                    break
        if leaked:
            status, reason, rc = "fail", None, 1
            evidence = f"문서 경로에서 설정·비밀·백업 후보 파일 {len(leaked)}개 발견: " + ", ".join(leaked[:5])
        elif unresolved:
            status, reason, rc = "unknown", "manual_review_required", 2
            evidence = "일부 root/alias 경로를 확인하지 못했습니다: " + ", ".join(unresolved[:5])
        elif not roots:
            status, reason, rc = "unknown", "manual_review_required", 2
            evidence = "Nginx 문서 경로를 찾지 못했습니다."
        else:
            status, reason, rc = "pass", None, 0
            evidence = f"문서 경로 {len(roots)}개, 파일 {scanned}개에서 설정·비밀·백업 후보를 찾지 못했습니다."
    except (OSError, ValueError) as exc:
        status, reason, rc, evidence = "unknown", "manual_review_required", 2, str(exc)[:1024]
    print(json.dumps({"schema_version": 1, "code": CODE, "status": status,
                      "reason_code": reason, "evidence": evidence}, ensure_ascii=False))
    return rc

sys.exit(report())
PY
