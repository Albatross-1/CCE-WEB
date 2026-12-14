#!/usr/bin/env bash
CODE=WEB-08
TITLE='웹 서비스 파일 업로드 및 다운로드 용량 제한'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"승인된 업로드 한도에 맞춰 client_max_body_size를 설정합니다. 프록시, 애플리케이션, 로드밸런서의 제한과 일치시키고 무제한 값 0은 사용하지 않습니다.","impact":"한도를 낮추면 정상적인 대용량 업로드가 실패할 수 있습니다. Nginx, 로드밸런서, 애플리케이션의 제한을 맞춰야 합니다.","consent_flag":null,"inputs":[],"check_available":true,"guide":["승인된 업로드 한도에 맞춰 client_max_body_size를 설정합니다. 프록시, 애플리케이션, 로드밸런서의 제한과 일치시키고 무제한 값 0은 사용하지 않습니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-08.sh"],"problem":"업로드 크기 제한이 없거나 과도하게 크면 큰 요청으로 디스크·메모리·백엔드 자원을 소진시킬 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
