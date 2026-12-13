#!/usr/bin/env bash
CODE=WEB-08
TITLE='웹 서비스 파일 업로드 및 다운로드 용량 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"승인된 업로드 한도에 맞춰 client_max_body_size를 설정합니다. 프록시, 애플리케이션, 로드밸런서의 제한과 일치시키고 무제한 값 0은 사용하지 않습니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["승인된 업로드 한도에 맞춰 client_max_body_size를 설정합니다. 프록시, 애플리케이션, 로드밸런서의 제한과 일치시키고 무제한 값 0은 사용하지 않습니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-08.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
