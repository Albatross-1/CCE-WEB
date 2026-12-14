#!/usr/bin/env bash
CODE=WEB-22
TITLE='에러 페이지 관리'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"각 server 블록에 기관 승인 오류 페이지를 구성합니다. 404와 5xx 페이지에 경로, 서버 정보, 내부 오류가 노출되지 않는지 확인합니다.","impact":"오류 페이지를 바꾸면 애플리케이션이 기대하는 응답 본문이나 상태 코드가 달라질 수 있습니다. 4xx/5xx 경로를 모두 시험하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["각 server 블록에 기관 승인 오류 페이지를 구성합니다. 404와 5xx 페이지에 경로, 서버 정보, 내부 오류가 노출되지 않는지 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-22.sh"],"problem":"기본 오류 페이지가 상세 오류·경로·버전·upstream 정보를 표시하면 내부 구현 정보를 외부에 노출할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
