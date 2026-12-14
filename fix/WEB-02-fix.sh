#!/usr/bin/env bash
CODE=WEB-02
TITLE='취약한 비밀번호 사용 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"관리 콘솔과 애플리케이션의 인증 정책을 확인합니다. 길이·복잡도·유출 비밀번호 차단·MFA 기준을 적용하고 Nginx Basic Auth를 쓴다면 사용자별 강한 해시 비밀번호를 사용합니다.","impact":"정책을 강화하면 기존 사용자나 서비스 계정의 인증이 실패할 수 있습니다. 계정 회전, 비밀번호 재설정, MFA 등록 계획을 함께 준비하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["관리 콘솔과 애플리케이션의 인증 정책을 확인합니다. 길이·복잡도·유출 비밀번호 차단·MFA 기준을 적용하고 Nginx Basic Auth를 쓴다면 사용자별 강한 해시 비밀번호를 사용합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"애플리케이션·관리 콘솔·인증 제공자가 약하거나 재사용된 비밀번호를 허용하면 계정 탈취 위험이 커집니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
