#!/usr/bin/env bash
CODE=WEB-01
TITLE='Default 관리자 계정명 변경'
REASON='기본 관리자 계정은 Tomcat·JEUS 또는 애플리케이션 관리 콘솔에서 확인해야 합니다. Nginx 설정만으로 적용 여부를 판단하지 않습니다.'
exec python3 "$(dirname -- "$0")/manual_check.py" "$CODE" "$TITLE" "$REASON"
