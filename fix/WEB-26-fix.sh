#!/usr/bin/env bash
CODE=WEB-26
TITLE='로그 디렉터리 및 파일 권한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"활성 access/error 로그와 회전 로그 디렉터리의 소유자·그룹·모드·ACL을 확인합니다. 기타 사용자 권한을 제거하되 Nginx와 logrotate 쓰기 권한을 유지합니다.","impact":"권한을 바꾸면 Nginx, logrotate, 로그 수집기가 로그를 기록·회전·수집하지 못할 수 있습니다. 필요한 소유자와 그룹을 확인하고 재귀 권한 변경은 피하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["활성 access/error 로그와 회전 로그 디렉터리의 소유자·그룹·모드·ACL을 확인합니다. 기타 사용자 권한을 제거하되 Nginx와 logrotate 쓰기 권한을 유지합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-26.sh"],"problem":"로그 파일이나 디렉터리에 과도한 읽기·쓰기 권한이 있으면 요청 정보가 노출되거나 감사 로그가 변조·삭제될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
