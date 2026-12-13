#!/usr/bin/env bash
CODE=WEB-17
TITLE='웹 서비스 가상 디렉토리 삭제'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"alias 가상 경로를 허용 목록과 대조합니다. 사용하지 않는 alias를 제거하고 남길 경로는 문서 루트 및 파일 권한 정책에 맞춥니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["alias 가상 경로를 허용 목록과 대조합니다. 사용하지 않는 alias를 제거하고 남길 경로는 문서 루트 및 파일 권한 정책에 맞춥니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-17.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
