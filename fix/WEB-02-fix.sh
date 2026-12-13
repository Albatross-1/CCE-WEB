#!/usr/bin/env bash
CODE=WEB-02
TITLE='취약한 비밀번호 사용 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"관리 콘솔과 애플리케이션의 인증 정책을 확인합니다. 길이·복잡도·유출 비밀번호 차단·MFA 기준을 적용하고 Nginx Basic Auth를 쓴다면 사용자별 강한 해시 비밀번호를 사용합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["관리 콘솔과 애플리케이션의 인증 정책을 확인합니다. 길이·복잡도·유출 비밀번호 차단·MFA 기준을 적용하고 Nginx Basic Auth를 쓴다면 사용자별 강한 해시 비밀번호를 사용합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
