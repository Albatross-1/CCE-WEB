#!/usr/bin/env bash
CODE=WEB-20
TITLE='SSL/TLS 활성화'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"TLS 종료 위치가 Nginx인지 ALB인지 기준값으로 명확히 합니다. Nginx 종료라면 인증서·개인키 권한과 프로토콜 정책을 설정하고 외부 연결 및 갱신을 확인합니다.","impact":"프로토콜과 인증서 변경은 구형 클라이언트 연결이나 인증서 갱신에 영향을 줄 수 있습니다. TLS 종료 지점과 호환 클라이언트를 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["TLS 종료 위치가 Nginx인지 ALB인지 기준값으로 명확히 합니다. Nginx 종료라면 인증서·개인키 권한과 프로토콜 정책을 설정하고 외부 연결 및 갱신을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-20.sh"],"problem":"TLS가 없거나 약한 프로토콜·인증서 설정을 사용하면 사용자와 서버 사이의 트래픽이 도청·변조될 위험이 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
