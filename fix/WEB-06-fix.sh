#!/usr/bin/env bash
CODE=WEB-06
TITLE='웹 서비스 상위 디렉터리 접근 제한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"관리·비공개 경로를 기준 목록으로 만들고 각 location에 인증, deny all 또는 명시적 403/404 응답을 설정합니다. 하위 location의 재허용 규칙도 검토합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["관리·비공개 경로를 기준 목록으로 만들고 각 location에 인증, deny all 또는 명시적 403/404 응답을 설정합니다. 하위 location의 재허용 규칙도 검토합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-06.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
