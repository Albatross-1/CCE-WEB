#!/usr/bin/env bash
CODE=WEB-25
TITLE='주기적 보안 패치 및 벤더 권고사항 적용'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"배포판 및 Nginx 벤더의 보안 공지를 확인하고 승인된 유지보수 절차로 패치합니다. 패치 후 nginx -t, 설정 diff, 서비스 상태와 롤백 계획을 확인합니다.","impact":"패키지 업데이트는 모듈·설정 호환성이나 서비스 재시작에 영향을 줄 수 있습니다. 패키지 출처, 변경 내역, 롤백 패키지를 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["배포판 및 Nginx 벤더의 보안 공지를 확인하고 승인된 유지보수 절차로 패치합니다. 패치 후 nginx -t, 설정 diff, 서비스 상태와 롤백 계획을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-25.sh"],"problem":"보안 패치가 누락된 Nginx나 모듈은 공개된 취약점의 공격 대상이 될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
