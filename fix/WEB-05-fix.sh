#!/usr/bin/env bash
CODE=WEB-05
TITLE='지정하지 않은 CGI/ISAPI 실행 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"FastCGI/uWSGI/SCGI 전달 location을 업무 허용 경로로 한정합니다. CGI가 필요 없다면 관련 전달 설정을 제거하고 애플리케이션 경로별 동작을 검증합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["FastCGI/uWSGI/SCGI 전달 location을 업무 허용 경로로 한정합니다. CGI가 필요 없다면 관련 전달 설정을 제거하고 애플리케이션 경로별 동작을 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-05.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
