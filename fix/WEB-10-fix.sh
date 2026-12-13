#!/usr/bin/env bash
CODE=WEB-10
TITLE='불필요한 프록시 설정 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"proxy_pass와 upstream을 업무 승인 백엔드 목록과 대조합니다. 불필요한 전달 대상은 제거하고 허용 백엔드 기준값을 유지합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["proxy_pass와 upstream을 업무 승인 백엔드 목록과 대조합니다. 불필요한 전달 대상은 제거하고 허용 백엔드 기준값을 유지합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-10.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
