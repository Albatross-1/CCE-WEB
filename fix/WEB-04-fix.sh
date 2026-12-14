#!/usr/bin/env bash
CODE=WEB-04
TITLE='웹 서비스 디렉터리 리스팅 방지 설정'
FIX_MODE=auto
FIX_METADATA='{"mode":"auto","description":"활성 Nginx 설정의 autoindex를 off로 제한합니다. 자동 조치 뒤 nginx -t와 실제 디렉터리 URL 응답을 확인합니다.","impact":"목록을 끄면 디렉터리 목록을 사용하는 배포·파일 공유 기능이 영향을 받을 수 있습니다. 필요한 파일은 명시적 링크나 애플리케이션 화면으로 제공하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["활성 Nginx 설정의 autoindex를 off로 제한합니다. 자동 조치 뒤 nginx -t와 실제 디렉터리 URL 응답을 확인합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-04.sh"],"problem":"autoindex가 켜진 디렉터리는 인덱스 파일이 없을 때 내부 파일 목록을 웹에 노출할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
