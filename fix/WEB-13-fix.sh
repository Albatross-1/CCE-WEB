#!/usr/bin/env bash
CODE=WEB-13
TITLE='웹 서비스 설정 파일 노출 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"설정 파일·비밀 파일이 URL로 노출되지 않도록 location 차단 규칙을 검토합니다. dotfile, 백업 확장자, 설정 확장자와 인증서 키 경로를 포함해 확인합니다.","impact":"전역 차단 규칙은 인증서 검증용 well-known 경로나 정상 공개 파일을 막을 수 있습니다. 필요한 예외를 명시하고 공개 URL을 시험하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["설정 파일·비밀 파일이 URL로 노출되지 않도록 location 차단 규칙을 검토합니다. dotfile, 백업 확장자, 설정 확장자와 인증서 키 경로를 포함해 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"dotfile, 백업 파일, 설정 파일, 소스 파일에 대한 차단이 없으면 인증 정보·내부 경로·구현 정보가 웹으로 노출될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
