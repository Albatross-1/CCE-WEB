# CCE-WEB

2026년 한국인터넷진흥원 상세가이드의 웹 서비스 점검 항목입니다. 작업을 맡으면 담당자 열에 이름을 적습니다.

`check/`와 `fix/`에는 README의 WEB-01~WEB-26 항목별 스크립트가 있습니다. 구현 범위는 Linux Nginx 설정이며, Tomcat·JEUS·IIS 등 전체 웹/WAS 제품군을 포괄하지 않습니다. Nginx에서 확인할 수 없는 관리자 계정과 LDAP 사용 여부는 자동으로 `not_applicable` 처리하지 않고 `unknown`과 종료 코드 2로 반환합니다. WEB-03은 Nginx Basic Auth 파일을 확인하고, Tomcat/JEUS 비밀번호 파일 전체 목록이 필요하므로 `ALBATROSS_CCE_BASELINE`의 `WEB-03.password_files`에 파일 경로를 지정해야 합니다.

| 코드 | 항목 | 담당자 |
| --- | --- | --- |
| WEB-01 | Default 관리자 계정명 변경 | |
| WEB-02 | 취약한 비밀번호 사용 제한 | |
| WEB-03 | 비밀번호 파일 권한 관리 | |
| WEB-04 | 웹 서비스 디렉터리 리스팅 방지 설정 | |
| WEB-05 | 지정하지 않은 CGI/ISAPI 실행 제한 | |
| WEB-06 | 웹 서비스 상위 디렉터리 접근 제한 설정 | |
| WEB-07 | 웹 서비스 경로 내 불필요한 파일 제거 | |
| WEB-08 | 웹 서비스 파일 업로드 및 다운로드 용량 제한 | |
| WEB-09 | 웹 서비스 프로세스 권한 제한 | |
| WEB-10 | 불필요한 프록시 설정 제한 | |
| WEB-11 | 웹 서비스 경로 설정 | |
| WEB-12 | 웹 서비스 링크 사용 금지 | |
| WEB-13 | 웹 서비스 설정 파일 노출 제한 | |
| WEB-14 | 웹 서비스 경로 내 파일의 접근 통제 | |
| WEB-15 | 웹 서비스의 불필요한 스크립트 매핑 제거 | |
| WEB-16 | 웹 서비스 헤더 정보 노출 제한 | |
| WEB-17 | 웹 서비스 가상 디렉토리 삭제 | |
| WEB-18 | 웹 서비스 WebDAV 비활성화 | |
| WEB-19 | 웹 서비스 SSI(Server Side Includes) 사용 제한 | |
| WEB-20 | SSL/TLS 활성화 | |
| WEB-21 | HTTP 리디렉션 | |
| WEB-22 | 에러 페이지 관리 | |
| WEB-23 | LDAP 알고리즘 적절하게 구성 | |
| WEB-24 | 별도의 업로드 경로 사용 및 권한 설정 | |
| WEB-25 | 주기적 보안 패치 및 벤더 권고사항 적용 | |
| WEB-26 | 로그 디렉터리 및 파일 권한 설정 | |

## 조치 스크립트

`fix/`에는 WEB-01~WEB-26 항목별 스크립트, `fix_common.sh`, `fix_state.py`가 있습니다. 모든 스크립트는 `--describe`, `--dry-run`, `--apply` 인터페이스와 계약 버전 2 JSON을 사용합니다.

```bash
sudo bash fix/WEB-04-fix.sh --describe
sudo bash fix/WEB-04-fix.sh --dry-run
sudo bash fix/WEB-04-fix.sh --apply
sudo bash fix/WEB-18-fix.sh --apply --accept-access-impact
sudo bash fix/WEB-04-fix.sh --rollback --backup-id "<backup_id>"
```

자동 조치는 WEB-04(autoindex 비활성화), WEB-16(server_tokens 제한), WEB-18(WebDAV 비활성화), WEB-19(SSI 비활성화)입니다. WEB-18과 WEB-19는 기존 기능을 끌 수 있어 실제 적용에 `--accept-access-impact` 동의가 필요합니다. 적용 전 `/var/backups/kisa/<항목>/<백업-ID>/`에 설정 파일을 백업하고, `nginx -t`, reload, 해당 항목 재점검을 수행합니다. 재점검이 실패하면 자동 복구를 시도합니다. 롤백은 적용 이후 대상 파일이 바뀌지 않은 경우에만 허용됩니다. 그 밖의 항목은 애플리케이션·백엔드·TLS 종료 위치·경로별 맥락을 알아야 해서 수동 조치로 안내합니다. 점검 결과가 자동으로 나와도 변경의 안전한 값을 환경에서 결정해야 하면 조치는 수동일 수 있습니다.

수동 항목은 `--describe` 또는 `--apply` 결과에서 `problem`(문제·위험), `impact`(조치 시 서비스 영향), `resolution_steps`(해결 절차), `verification_steps`(확인 방법)을 확인하세요. `--apply`를 지정해도 시스템은 변경하지 않고 같은 안내를 JSON으로 출력한 뒤 종료 코드 2를 반환합니다. 환경별 승인이 필요한 수동 항목에는 자동 실행 명령이나 자동 롤백 명령을 표시하지 않습니다. 앱 계정, 비밀번호 정책, LDAP 등 Nginx 설정만으로 판정할 수 없는 항목은 담당 제품/인증 계층의 조치가 필요합니다. `--contract-version`은 계약 버전 2를 출력합니다.

Python 회귀 테스트는 `python3 -m unittest discover -s tests -v`로 실행합니다. README와 check/fix 목록 일치, 전체 점검 스크립트의 JSON·종료 코드 일치, 수동 조치의 무변경 계약, 모든 조치 설명 계약, Nginx include 파서와 자동 조치 계획을 검사합니다. 점검 테스트는 현재 호스트에서 읽기 전용 실행하므로 Nginx가 없으면 정상적으로 `unknown`을 받습니다. 실제 Nginx 판정은 대상 서비스가 설치된 격리 환경에서 확인해야 합니다. 자동 변경 `--apply`는 실행하지 않습니다.

WEB-03은 관리자가 확인한 Tomcat/JEUS 비밀번호 파일 전체 목록을, WEB-15는 스크립트 전달을 허용할 Nginx location 표현식을 `ALBATROSS_CCE_BASELINE`에 지정합니다. WEB-15 전달 설정이 없으면 Nginx 기준으로 적용 대상 없음으로 통과하고, 설정이 있으나 기준값이 없으면 수동 확인을 반환합니다.

```json
{
  "WEB-03": {"password_files": ["/opt/tomcat/conf/tomcat-users.xml"]},
  "WEB-15": {"allowed_locations": ["location ~ \\.php$"]}
}
```
