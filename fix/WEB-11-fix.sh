#!/usr/bin/env bash
CODE=WEB-11
TITLE='웹 서비스 경로 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"기본 문서 경로 대신 승인된 전용 경로를 정하고 root·alias가 그 경로 밖을 가리키지 않도록 수정합니다. 정적 파일 소유권과 배포 경로를 함께 검증합니다.","impact":"설정 파일을 바꾸기 전에 해당 서비스의 사용 여부와 운영 기준을 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["기본 문서 경로 대신 승인된 전용 경로를 정하고 root·alias가 그 경로 밖을 가리키지 않도록 수정합니다. 정적 파일 소유권과 배포 경로를 함께 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-11.sh"]}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
