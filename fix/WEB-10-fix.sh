#!/usr/bin/env bash
CODE=WEB-10
TITLE='불필요한 프록시 설정 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"proxy_pass와 upstream을 업무 승인 백엔드 목록과 대조합니다. 불필요한 전달 대상은 제거하고 허용 백엔드 기준값을 유지합니다.","impact":"필요한 백엔드나 location을 제거하면 서비스 요청이 실패합니다. 승인된 목적지와 포트, 서비스 소유자를 확인한 뒤 변경하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["proxy_pass와 upstream을 업무 승인 백엔드 목록과 대조합니다. 불필요한 전달 대상은 제거하고 허용 백엔드 기준값을 유지합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-10.sh"],"problem":"승인되지 않은 upstream이나 proxy_pass 대상이 있으면 웹 서버가 내부 서비스로 요청을 전달하거나 비인가 백엔드에 데이터를 보낼 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
