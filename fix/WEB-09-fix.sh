#!/usr/bin/env bash
CODE=WEB-09
TITLE='웹 서비스 프로세스 권한 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Nginx master는 필요한 포트 바인딩 권한만 갖고 worker는 전용 비로그인 계정으로 실행하도록 확인합니다. 변경 시 파일 접근, capability, systemd 유닛 영향도 검증합니다.","impact":"실행 계정을 바꾸면 정적 파일 읽기, 로그 쓰기, 소켓·포트 접근이 깨질 수 있습니다. master와 worker의 역할 및 권한을 구분하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["Nginx master는 필요한 포트 바인딩 권한만 갖고 worker는 전용 비로그인 계정으로 실행하도록 확인합니다. 변경 시 파일 접근, capability, systemd 유닛 영향도 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-09.sh"],"problem":"Nginx worker가 필요 이상 높은 권한으로 동작하면 웹 취약점 악용 시 호스트 파일과 서비스에 미치는 피해가 커집니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
