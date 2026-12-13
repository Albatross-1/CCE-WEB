#!/usr/bin/env bash
CODE=WEB-23
TITLE='LDAP 알고리즘 적절하게 구성'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"LDAP 인증을 사용하는 경우 TLS 인증서 검증과 승인된 서명 알고리즘을 적용합니다. LDAP를 사용하지 않으면 적용 대상이 아님을 기록합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["LDAP 인증을 사용하는 경우 TLS 인증서 검증과 승인된 서명 알고리즘을 적용합니다. LDAP를 사용하지 않으면 적용 대상이 아님을 기록합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
