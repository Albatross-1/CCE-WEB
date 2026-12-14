#!/usr/bin/env bash
CODE=WEB-11
TITLE='웹 서비스 경로 설정'
FIX_MODE=guide_only
FIX_METADATA='{"mode":"manual","description":"기본 문서 경로 대신 승인된 전용 경로를 정하고 root·alias가 그 경로 밖을 가리키지 않도록 수정합니다. 정적 파일 소유권과 배포 경로를 함께 검증합니다.","impact":"root 경로를 옮기면 정적 자원, URL 라우팅, 배포 경로가 달라질 수 있습니다. 공개 콘텐츠와 내부 파일의 실제 경로를 먼저 확인하세요.","consent_flag":null,"inputs":[],"check_available":true,"guide":["기본 문서 경로 대신 승인된 전용 경로를 정하고 root·alias가 그 경로 밖을 가리키지 않도록 수정합니다. 정적 파일 소유권과 배포 경로를 함께 검증합니다."],"platform_commands":["sudo nginx -t","sudo systemctl reload nginx.service","sudo bash check/WEB-11.sh"],"problem":"웹 서비스 경로가 애플리케이션 코드·설정·업로드 영역까지 포함하면 공개 문서 루트에서 내부 파일을 직접 제공할 수 있습니다."}'
source "$(dirname -- "$0")/fix_common.sh" || exit 3
fix_main "$0" "$@"
