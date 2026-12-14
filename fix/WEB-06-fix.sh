#!/usr/bin/env bash
CODE=WEB-06
TITLE='웹 서비스 상위 디렉터리 접근 제한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"관리·비공개 경로를 기준 목록으로 만들고 각 location에 인증, deny all 또는 명시적 403/404 응답을 설정합니다. 하위 location의 재허용 규칙도 검토합니다.","impact":"차단 규칙이 넓거나 location 우선순위가 잘못되면 정상 페이지와 API까지 403/404가 될 수 있습니다. 공개 경로와 비공개 경로를 구분해 시험하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["관리·비공개 경로를 기준 목록으로 만들고 각 location에 인증, deny all 또는 명시적 403/404 응답을 설정합니다. 하위 location의 재허용 규칙도 검토합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-06.sh"],"problem":"상위 경로, alias 또는 민감 디렉터리에 대한 접근 제한이 빠지면 설정·비밀·내부 파일이 URL로 노출될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
