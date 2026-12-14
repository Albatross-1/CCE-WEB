#!/usr/bin/env bash
CODE=WEB-05
TITLE='지정하지 않은 CGI/ISAPI 실행 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"FastCGI/uWSGI/SCGI 전달 location을 업무 허용 경로로 한정합니다. CGI가 필요 없다면 관련 전달 설정을 제거하고 애플리케이션 경로별 동작을 검증합니다.","impact":"허용 경로를 좁히면 기존 동적 URL이 동작하지 않을 수 있습니다. 사용 중인 endpoint와 정적 파일 경로를 먼저 목록화하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["FastCGI/uWSGI/SCGI 전달 location을 업무 허용 경로로 한정합니다. CGI가 필요 없다면 관련 전달 설정을 제거하고 애플리케이션 경로별 동작을 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-05.sh"],"problem":"범위가 넓은 FastCGI·uWSGI·SCGI 전달 규칙은 의도하지 않은 경로나 파일을 백엔드 스크립트 실행기로 넘길 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
