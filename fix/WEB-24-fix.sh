#!/usr/bin/env bash
CODE=WEB-24
TITLE='별도의 업로드 경로 사용 및 권한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"업로드 경로를 문서 루트와 분리하고 웹에서 직접 실행·열람되지 않도록 설정합니다. 전용 그룹과 최소 권한을 적용하고 client body 임시 경로도 확인합니다.","impact":"업로드 경로를 옮기거나 공개 접근을 막으면 기존 다운로드 URL과 애플리케이션 권한이 달라질 수 있습니다. 업로드·조회 흐름을 함께 시험하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["업로드 경로를 문서 루트와 분리하고 웹에서 직접 실행·열람되지 않도록 설정합니다. 전용 그룹과 최소 권한을 적용하고 client body 임시 경로도 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-24.sh"],"problem":"업로드 파일을 공개 document root에 두면 사용자가 직접 조회하거나, 설정에 따라 업로드된 스크립트가 실행될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
