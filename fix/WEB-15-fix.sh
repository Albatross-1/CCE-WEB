#!/usr/bin/env bash
CODE=WEB-15
TITLE='웹 서비스의 불필요한 스크립트 매핑 제거'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"불필요한 FastCGI, uWSGI, SCGI 등 스크립트 전달 규칙을 제거합니다. 필요한 동적 경로만 허용하고 정적 파일 경로가 실행 핸들러로 전달되지 않게 합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["불필요한 FastCGI, uWSGI, SCGI 등 스크립트 전달 규칙을 제거합니다. 필요한 동적 경로만 허용하고 정적 파일 경로가 실행 핸들러로 전달되지 않게 합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
