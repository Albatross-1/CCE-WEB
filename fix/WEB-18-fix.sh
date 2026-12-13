#!/usr/bin/env bash
CODE=WEB-18
TITLE='웹 서비스 WebDAV 비활성화'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"WebDAV가 실제로 필요한지 확인합니다. 불필요하면 dav_methods와 dav_ext_methods를 비활성화합니다. 자동 적용은 서비스 기능에 영향이 있을 수 있어 동의가 필요합니다.","impact":"기존 기능을 비활성화할 수 있어 사전 확인이 필요합니다.","consent_flag":"--accept-access-impact","inputs":[],"check_available":true,"guide":["WebDAV가 실제로 필요한지 확인합니다. 불필요하면 dav_methods와 dav_ext_methods를 비활성화합니다. 자동 적용은 서비스 기능에 영향이 있을 수 있어 동의가 필요합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-18.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
