#!/usr/bin/env bash
CODE=WEB-01
TITLE='Default 관리자 계정명 변경'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Nginx 자체에는 일반적으로 기본 관리자 계정이 없습니다. 관리 콘솔이나 애플리케이션의 기본 계정명을 확인해 전용 관리자명으로 바꾸고 운영 계정 목록을 갱신합니다.","impact":"기본 계정을 비활성화하거나 이름을 바꾸면 기존 운영자와 자동화 작업이 로그인하지 못할 수 있습니다. 개인별 대체 관리자 계정과 복구 경로를 먼저 확보하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["Nginx 자체에는 일반적으로 기본 관리자 계정이 없습니다. 관리 콘솔이나 애플리케이션의 기본 계정명을 확인해 전용 관리자명으로 바꾸고 운영 계정 목록을 갱신합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"관리 콘솔·애플리케이션에 기본 또는 공유 관리자 계정이 남아 있으면 계정 추측이나 탈취 시 관리자 권한으로 이어질 수 있습니다. Nginx 자체에는 일반 관리자 계정이 없습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
