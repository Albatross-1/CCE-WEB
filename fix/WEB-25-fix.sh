#!/usr/bin/env bash
CODE=WEB-25
TITLE='주기적 보안 패치 및 벤더 권고사항 적용'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"배포판 및 Nginx 벤더의 보안 공지를 확인하고 승인된 유지보수 절차로 패치합니다. 패치 후 nginx -t, 설정 diff, 서비스 상태와 롤백 계획을 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["배포판 및 Nginx 벤더의 보안 공지를 확인하고 승인된 유지보수 절차로 패치합니다. 패치 후 nginx -t, 설정 diff, 서비스 상태와 롤백 계획을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-25.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
