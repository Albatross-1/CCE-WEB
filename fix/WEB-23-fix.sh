#!/usr/bin/env bash
CODE=WEB-23
TITLE='LDAP 알고리즘 적절하게 구성'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"LDAP 인증을 사용하는 경우 TLS 인증서 검증과 승인된 서명 알고리즘을 적용합니다. LDAP를 사용하지 않으면 적용 대상이 아님을 기록합니다.","impact":"TLS 검증 강화는 잘못된 CA·인증서 이름·만료 인증서를 사용하는 기존 LDAP 연결을 실패시킬 수 있습니다. 실제 인증 경로와 CA를 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["LDAP 인증을 사용하는 경우 TLS 인증서 검증과 승인된 서명 알고리즘을 적용합니다. LDAP를 사용하지 않으면 적용 대상이 아님을 기록합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"LDAP 연결에서 서버 인증서 검증이나 안전한 서명 알고리즘을 적용하지 않으면 인증 정보가 노출되거나 중간자 서버에 연결될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
