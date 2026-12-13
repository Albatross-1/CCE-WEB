#!/usr/bin/env bash
CODE=WEB-01
TITLE='Default 관리자 계정명 변경'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Nginx 자체에는 일반적으로 기본 관리자 계정이 없습니다. 관리 콘솔이나 애플리케이션의 기본 계정명을 확인해 전용 관리자명으로 바꾸고 운영 계정 목록을 갱신합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["Nginx 자체에는 일반적으로 기본 관리자 계정이 없습니다. 관리 콘솔이나 애플리케이션의 기본 계정명을 확인해 전용 관리자명으로 바꾸고 운영 계정 목록을 갱신합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
