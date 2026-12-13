#!/usr/bin/env bash
CODE=WEB-26
TITLE='로그 디렉터리 및 파일 권한 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"활성 access/error 로그와 회전 로그 디렉터리의 소유자·그룹·모드·ACL을 확인합니다. 기타 사용자 권한을 제거하되 Nginx와 logrotate 쓰기 권한을 유지합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["활성 access/error 로그와 회전 로그 디렉터리의 소유자·그룹·모드·ACL을 확인합니다. 기타 사용자 권한을 제거하되 Nginx와 logrotate 쓰기 권한을 유지합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-26.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
