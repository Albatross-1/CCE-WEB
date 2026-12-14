#!/usr/bin/env bash
CODE=WEB-14
TITLE='웹 서비스 경로 내 파일의 접근 통제'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"WEB-14 점검에서 확인된 설정, 인증 파일, 문서 경로의 소유권·그룹·모드·ACL을 검토합니다. 최소 권한만 부여하고 설정 파일에는 기타 사용자 접근을 허용하지 않습니다.","impact":"권한을 줄이면 Nginx worker, 배포 도구, 로그 수집기가 필요한 파일을 읽거나 쓸 수 없게 될 수 있습니다. 경로별 접근 주체를 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["WEB-14 점검에서 확인된 설정, 인증 파일, 문서 경로의 소유권·그룹·모드·ACL을 검토합니다. 최소 권한만 부여하고 설정 파일에는 기타 사용자 접근을 허용하지 않습니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-14.sh"],"problem":"Nginx 설정·인증 파일·웹 콘텐츠의 소유권과 ACL이 느슨하면 비인가 사용자가 파일을 읽거나 설정을 바꿀 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
