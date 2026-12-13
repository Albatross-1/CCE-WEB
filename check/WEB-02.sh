#!/usr/bin/env bash
CODE=WEB-02
TITLE='취약한 비밀번호 사용 제한'
REASON='비밀번호 정책은 애플리케이션 또는 인증 제공자가 관리합니다. 길이·복잡도·유출 비밀번호 차단 정책을 확인하세요.'
exec python3 "$(dirname -- "$0")/manual_check.py" "$CODE" "$TITLE" "$REASON"
