#!/usr/bin/env bash
# /check/WEB-25.sh
# WEB-25 주기적 보안 패치 및 벤더 권고사항 적용
#
# 표준 경로의 로컬 Nginx 바이너리에서 제품 버전을 확인한다.
# [양호] 보안 패치가 적용되고 정기적인 패치 관리 절차가 운영됨
# [수동 확인] 실행 바이너리와 배포판 패키지 빌드, 보안 공지 및 패치 이력을 대조한다.
# [기준] 2026 KISA 상세가이드 347쪽
# [실행] sudo bash check/WEB-25.sh (읽기 전용)
# [종료 코드] 2=수동 확인 또는 증거 수집 불가

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-25"

import re
from pathlib import Path


def collect_evidence():
    for binary in (Path("/usr/sbin/nginx"), Path("/usr/bin/nginx")):
        if binary.is_file():
            result = subprocess.run([str(binary), "-v"], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                    universal_newlines=True, timeout=4, check=True)
            version = re.search(r"(?m)^nginx version: nginx/([0-9]+(?:\.[0-9]+)+)\s*$",
                                result.stderr + result.stdout)
            if version:
                return f"로컬 Nginx 바이너리 버전 {version[1]}. 배포판 패키지 빌드와 보안 공지·패치 기록을 대조하세요."
    return "표준 경로의 Nginx 바이너리 버전을 확인하지 못했습니다. 실행 바이너리와 패치 기록을 확인하세요."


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
