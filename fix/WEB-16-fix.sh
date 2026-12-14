#!/usr/bin/env bash
CODE=WEB-16
TITLE='웹 서비스 헤더 정보 노출 제한'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"server_tokens를 off로 설정해 버전 정보를 줄입니다. 자동 조치 뒤 nginx -t와 로컬·외부 응답의 Server 헤더를 확인합니다.","impact":"일반적으로 요청 처리는 바뀌지 않지만, 헤더를 파싱하던 모니터링이나 연동 시스템이 있다면 변경 후 호환성을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["server_tokens를 off로 설정해 버전 정보를 줄입니다. 자동 조치 뒤 nginx -t와 로컬·외부 응답의 Server 헤더를 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-16.sh"],"problem":"Server 응답 헤더의 상세 버전 정보는 공격자가 알려진 Nginx 취약점과 맞는 대상을 찾는 데 도움을 줄 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
