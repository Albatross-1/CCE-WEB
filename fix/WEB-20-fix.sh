#!/usr/bin/env bash
CODE=WEB-20
TITLE='SSL/TLS 활성화'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"TLS 종료 위치가 Nginx인지 ALB인지 기준값으로 명확히 합니다. Nginx 종료라면 인증서·개인키 권한과 프로토콜 정책을 설정하고 외부 연결 및 갱신을 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["TLS 종료 위치가 Nginx인지 ALB인지 기준값으로 명확히 합니다. Nginx 종료라면 인증서·개인키 권한과 프로토콜 정책을 설정하고 외부 연결 및 갱신을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-20.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
