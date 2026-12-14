#!/usr/bin/env bash
CODE=WEB-07
TITLE='웹 서비스 경로 내 불필요한 파일 제거'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"각 root와 alias에서 기본 설치 페이지, 샘플, 백업, 임시 파일을 찾아 소유 부서 확인 후 제거합니다. 실제 서비스 파일은 삭제 전에 백업합니다.","impact":"사용 중인 파일을 제거하면 서비스가 깨지거나 복구 자료가 사라질 수 있습니다. 소유 부서와 배포 재생성 여부를 확인한 뒤 격리·삭제하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["각 root와 alias에서 기본 설치 페이지, 샘플, 백업, 임시 파일을 찾아 소유 부서 확인 후 제거합니다. 실제 서비스 파일은 삭제 전에 백업합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-07.sh"],"problem":"기본 페이지, 샘플 앱, 백업·임시 파일이 문서 루트에 남아 있으면 내부 정보나 오래된 취약한 앱이 공개될 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
