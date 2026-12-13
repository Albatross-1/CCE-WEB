#!/usr/bin/env bash
CODE=WEB-21
TITLE='HTTP 리디렉션'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"TLS 종료 지점에서 HTTP 요청을 HTTPS로 리디렉션합니다. ALB에서 종료한다면 리스너 리디렉션과 전달 헤더 신뢰 설정을 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["TLS 종료 지점에서 HTTP 요청을 HTTPS로 리디렉션합니다. ALB에서 종료한다면 리스너 리디렉션과 전달 헤더 신뢰 설정을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-21.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
