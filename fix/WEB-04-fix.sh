#!/usr/bin/env bash
CODE=WEB-04
TITLE='웹 서비스 디렉터리 리스팅 방지 설정'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"활성 Nginx 설정의 autoindex를 off로 제한합니다. 자동 조치 뒤 nginx -t와 실제 디렉터리 URL 응답을 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["활성 Nginx 설정의 autoindex를 off로 제한합니다. 자동 조치 뒤 nginx -t와 실제 디렉터리 URL 응답을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-04.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
