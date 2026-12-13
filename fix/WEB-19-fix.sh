#!/usr/bin/env bash
CODE=WEB-19
TITLE='웹 서비스 SSI(Server Side Includes) 사용 제한'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"SSI가 필요한 페이지가 있는지 확인합니다. 불필요하면 ssi를 off로 설정합니다. 자동 적용은 SSI 기반 페이지에 영향을 줄 수 있어 동의가 필요합니다.","impact":"기존 기능을 비활성화할 수 있어 사전 확인이 필요합니다.","consent_flag":"--accept-access-impact","inputs":[],"check_available":true,"guide":["SSI가 필요한 페이지가 있는지 확인합니다. 불필요하면 ssi를 off로 설정합니다. 자동 적용은 SSI 기반 페이지에 영향을 줄 수 있어 동의가 필요합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-19.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
