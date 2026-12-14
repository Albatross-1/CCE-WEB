#!/usr/bin/env bash
CODE=WEB-21
TITLE='HTTP 리디렉션'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"TLS 종료 지점에서 HTTP 요청을 HTTPS로 리디렉션합니다. ALB에서 종료한다면 리스너 리디렉션과 전달 헤더 신뢰 설정을 확인합니다.","impact":"로드밸런서 뒤에서 redirect를 잘못 구성하면 반복 리디렉션이나 HTTPS 접근 실패가 생길 수 있습니다. TLS 종료 지점과 전달 헤더 신뢰 범위를 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["TLS 종료 지점에서 HTTP 요청을 HTTPS로 리디렉션합니다. ALB에서 종료한다면 리스너 리디렉션과 전달 헤더 신뢰 설정을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-21.sh"],"problem":"HTTP 요청이 HTTPS로 전환되지 않으면 사용자가 암호화되지 않은 연결을 계속 사용할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
