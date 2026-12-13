#!/usr/bin/env bash
CODE=WEB-13
TITLE='웹 서비스 설정 파일 노출 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"설정 파일·비밀 파일이 URL로 노출되지 않도록 location 차단 규칙을 검토합니다. dotfile, 백업 확장자, 설정 확장자와 인증서 키 경로를 포함해 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["설정 파일·비밀 파일이 URL로 노출되지 않도록 location 차단 규칙을 검토합니다. dotfile, 백업 확장자, 설정 확장자와 인증서 키 경로를 포함해 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
