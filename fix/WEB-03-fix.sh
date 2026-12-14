#!/usr/bin/env bash
CODE=WEB-03
TITLE='비밀번호 파일 권한 관리'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"Basic Auth 파일 등 인증 비밀 파일의 경로를 확인하고 root 또는 웹 관리자 소유, 최소 읽기 권한으로 설정합니다. 백업과 배포 산출물에 비밀 파일이 포함되지 않게 합니다.","impact":"권한을 지나치게 제한하면 Nginx worker나 WAS가 인증 파일을 읽지 못해 인증이 실패할 수 있습니다. 실제 서비스 계정의 읽기 권한을 확인하세요.","consent_flag":null,"inputs":[],"check_available":false,"guide":["Basic Auth 파일 등 인증 비밀 파일의 경로를 확인하고 root 또는 웹 관리자 소유, 최소 읽기 권한으로 설정합니다. 백업과 배포 산출물에 비밀 파일이 포함되지 않게 합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service"],"problem":"Basic Auth 및 WAS 인증 파일의 과도한 읽기 권한은 비밀번호 해시와 인증 정보를 다른 로컬 사용자에게 노출할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
