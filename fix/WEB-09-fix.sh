#!/usr/bin/env bash
CODE=WEB-09
TITLE='웹 서비스 프로세스 권한 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Nginx master는 필요한 포트 바인딩 권한만 갖고 worker는 전용 비로그인 계정으로 실행하도록 확인합니다. 변경 시 파일 접근, capability, systemd 유닛 영향도 검증합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["Nginx master는 필요한 포트 바인딩 권한만 갖고 worker는 전용 비로그인 계정으로 실행하도록 확인합니다. 변경 시 파일 접근, capability, systemd 유닛 영향도 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-09.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
