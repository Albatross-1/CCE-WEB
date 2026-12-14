#!/usr/bin/env bash
CODE=WEB-19
TITLE='웹 서비스 SSI(Server Side Includes) 사용 제한'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"SSI가 필요한 페이지가 있는지 확인합니다. 불필요하면 ssi를 off로 설정합니다. 자동 적용은 SSI 기반 페이지에 영향을 줄 수 있어 동의가 필요합니다.","impact":"SSI를 끄면 SSI 지시문을 사용하는 기존 페이지가 렌더링되지 않을 수 있습니다. 의존 페이지를 확인하고 기능 시험을 준비하세요.","consent_flag":"--accept-access-impact","inputs":[],"check_available":true,"guide":["SSI가 필요한 페이지가 있는지 확인합니다. 불필요하면 ssi를 off로 설정합니다. 자동 적용은 SSI 기반 페이지에 영향을 줄 수 있어 동의가 필요합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-19.sh"],"problem":"불필요한 SSI(Server Side Includes)는 요청한 페이지에 서버 측 포함 기능을 열어 의도하지 않은 콘텐츠 처리와 정보 노출 위험을 만들 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
