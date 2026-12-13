#!/usr/bin/env bash
CODE=WEB-12
TITLE='웹 서비스 링크 사용 금지'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"심볼릭 링크를 사용하는 앱이 있는지 확인한 뒤 필요한 경우만 유지합니다. 비활성화는 파일 배포·공유 경로에 영향을 줄 수 있으므로 사전 검증 후 disable_symlinks 정책을 적용합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["심볼릭 링크를 사용하는 앱이 있는지 확인한 뒤 필요한 경우만 유지합니다. 비활성화는 파일 배포·공유 경로에 영향을 줄 수 있으므로 사전 검증 후 disable_symlinks 정책을 적용합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-12.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
