#!/usr/bin/env bash
CODE=WEB-15
TITLE='웹 서비스의 불필요한 스크립트 매핑 제거'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"불필요한 FastCGI, uWSGI, SCGI 등 스크립트 전달 규칙을 제거합니다. 필요한 동적 경로만 허용하고 정적 파일 경로가 실행 핸들러로 전달되지 않게 합니다.","impact":"location 매칭을 좁히면 기존 동적 endpoint가 처리되지 않을 수 있습니다. 승인된 실행 경로와 정적 경로를 각각 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["불필요한 FastCGI, uWSGI, SCGI 등 스크립트 전달 규칙을 제거합니다. 필요한 동적 경로만 허용하고 정적 파일 경로가 실행 핸들러로 전달되지 않게 합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"스크립트 핸들러가 불필요하거나 넓은 경로에 적용되면 정적·업로드 파일이 의도치 않게 실행기로 전달될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
