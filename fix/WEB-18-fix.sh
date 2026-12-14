#!/usr/bin/env bash
CODE=WEB-18
TITLE='웹 서비스 WebDAV 비활성화'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"WebDAV가 실제로 필요한지 확인합니다. 불필요하면 dav_methods와 dav_ext_methods를 비활성화합니다. 자동 적용은 서비스 기능에 영향이 있을 수 있어 동의가 필요합니다.","impact":"WebDAV를 끄면 이를 사용하는 배포·문서 공유 클라이언트가 동작하지 않을 수 있습니다. 사용 여부와 대체 경로를 먼저 확인하세요.","consent_flag":"--accept-access-impact","inputs":[],"check_available":true,"guide":["WebDAV가 실제로 필요한지 확인합니다. 불필요하면 dav_methods와 dav_ext_methods를 비활성화합니다. 자동 적용은 서비스 기능에 영향이 있을 수 있어 동의가 필요합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-18.sh"],"problem":"불필요한 WebDAV 메서드는 웹을 통한 파일 생성·수정·삭제 요청 표면을 넓힐 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
