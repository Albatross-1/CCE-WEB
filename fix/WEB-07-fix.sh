#!/usr/bin/env bash
CODE=WEB-07
TITLE='웹 서비스 경로 내 불필요한 파일 제거'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"각 root와 alias에서 기본 설치 페이지, 샘플, 백업, 임시 파일을 찾아 소유 부서 확인 후 제거합니다. 실제 서비스 파일은 삭제 전에 백업합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["각 root와 alias에서 기본 설치 페이지, 샘플, 백업, 임시 파일을 찾아 소유 부서 확인 후 제거합니다. 실제 서비스 파일은 삭제 전에 백업합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-07.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
