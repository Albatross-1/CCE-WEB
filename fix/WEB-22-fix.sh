#!/usr/bin/env bash
CODE=WEB-22
TITLE='에러 페이지 관리'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"각 server 블록에 기관 승인 오류 페이지를 구성합니다. 404와 5xx 페이지에 경로, 서버 정보, 내부 오류가 노출되지 않는지 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["각 server 블록에 기관 승인 오류 페이지를 구성합니다. 404와 5xx 페이지에 경로, 서버 정보, 내부 오류가 노출되지 않는지 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-22.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
