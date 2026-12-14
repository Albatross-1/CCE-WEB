#!/usr/bin/env bash
CODE=WEB-17
TITLE='웹 서비스 가상 디렉토리 삭제'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"alias 가상 경로를 허용 목록과 대조합니다. 사용하지 않는 alias를 제거하고 남길 경로는 문서 루트 및 파일 권한 정책에 맞춥니다.","impact":"alias를 제거하거나 범위를 좁히면 기존 정적 파일·API URL이 끊길 수 있습니다. 사용 여부와 실제 대상 경로를 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["alias 가상 경로를 허용 목록과 대조합니다. 사용하지 않는 alias를 제거하고 남길 경로는 문서 루트 및 파일 권한 정책에 맞춥니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-17.sh"],"problem":"불필요한 alias는 문서 루트 밖의 파일과 디렉터리를 URL 경로로 공개할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
