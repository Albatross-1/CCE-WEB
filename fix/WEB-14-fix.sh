#!/usr/bin/env bash
CODE=WEB-14
TITLE='웹 서비스 경로 내 파일의 접근 통제'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"WEB-14 점검에서 확인된 설정, 인증 파일, 문서 경로의 소유권·그룹·모드·ACL을 검토합니다. 최소 권한만 부여하고 설정 파일에는 기타 사용자 접근을 허용하지 않습니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["WEB-14 점검에서 확인된 설정, 인증 파일, 문서 경로의 소유권·그룹·모드·ACL을 검토합니다. 최소 권한만 부여하고 설정 파일에는 기타 사용자 접근을 허용하지 않습니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-14.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
