#!/usr/bin/env bash
CODE=WEB-24
TITLE='별도의 업로드 경로 사용 및 권한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"업로드 경로를 문서 루트와 분리하고 웹에서 직접 실행·열람되지 않도록 설정합니다. 전용 그룹과 최소 권한을 적용하고 client body 임시 경로도 확인합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["업로드 경로를 문서 루트와 분리하고 웹에서 직접 실행·열람되지 않도록 설정합니다. 전용 그룹과 최소 권한을 적용하고 client body 임시 경로도 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-24.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
