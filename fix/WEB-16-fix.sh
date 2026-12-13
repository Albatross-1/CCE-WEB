#!/usr/bin/env bash
CODE=WEB-16
TITLE='웹 서비스 헤더 정보 노출 제한'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"server_tokens를 off로 설정해 버전 정보를 줄입니다. 자동 조치 뒤 nginx -t와 로컬·외부 응답의 Server 헤더를 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["server_tokens를 off로 설정해 버전 정보를 줄입니다. 자동 조치 뒤 nginx -t와 로컬·외부 응답의 Server 헤더를 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-16.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
