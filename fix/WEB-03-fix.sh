#!/usr/bin/env bash
CODE=WEB-03
TITLE='비밀번호 파일 권한 관리'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Basic Auth 파일 등 인증 비밀 파일의 경로를 확인하고 root 또는 웹 관리자 소유, 최소 읽기 권한으로 설정합니다. 백업과 배포 산출물에 비밀 파일이 포함되지 않게 합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["Basic Auth 파일 등 인증 비밀 파일의 경로를 확인하고 root 또는 웹 관리자 소유, 최소 읽기 권한으로 설정합니다. 백업과 배포 산출물에 비밀 파일이 포함되지 않게 합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
