#!/usr/bin/env bash
# Standalone, read-only CCE check. Exit 0/pass, 1/fail, 2/manual.
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
exec /usr/bin/python3 -I -B - <<'PY'
import json
import subprocess
import sys

CODE = "WEB-09"

from pathlib import Path
import pwd


def check():
    master = command("systemctl", "show", "-p", "MainPID", "--value", "nginx.service").strip()
    if not master.isdecimal() or int(master) <= 1:
        return "unknown", "실행 중인 Nginx 마스터 PID를 확인하지 못했습니다."
    proc = Path("/proc", master)
    if not (proc / "cmdline").read_bytes().startswith(b"nginx: master process"):
        return "unknown", "systemd가 보고한 PID에서 Nginx 마스터를 확인하지 못했습니다."
    children = (proc / "task" / master / "children").read_text().split()
    workers = []
    for pid in children:
        child = Path("/proc", pid)
        if not (child / "cmdline").read_bytes().startswith(b"nginx: worker process"):
            continue
        fields = dict(line.split(":", 1) for line in (child / "status").read_text().splitlines() if ":" in line)
        uid = fields.get("Uid", "").split()
        caps = fields.get("CapEff", "").strip()
        if len(uid) != 4 or not caps:
            return "unknown", "Nginx 워커의 UID 또는 유효 권한을 읽지 못했습니다."
        if "0" in uid or int(caps, 16):
            return "fail", f"Nginx 워커 PID {pid}에 root UID 또는 유효 Linux capability가 있습니다."
        try:
            workers.append(pwd.getpwuid(int(uid[1])).pw_name)
        except KeyError:
            return "unknown", f"Nginx 워커 PID {pid}의 계정을 확인하지 못했습니다."
    if not workers:
        return "unknown", "실행 중인 Nginx 워커를 확인하지 못했습니다."
    accounts = ", ".join(sorted(set(workers)))
    if not set(workers) <= {"nginx", "www-data"}:
        return "unknown", f"워커 {len(workers)}개, 계정 {accounts}. 서비스 전용 계정인지 확인해야 합니다."
    return "pass", f"워커 {len(workers)}개, 서비스 계정 {accounts}, root UID·유효 capability 없음"

def command(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True, timeout=4, check=False)
    if result.returncode:
        raise ValueError(f"{args[0]} 실행 결과를 확인하지 못했습니다.")
    return result.stdout


def report():
    try:
        status, evidence = check()
    except ValueError as exc:
        status, evidence = "unknown", str(exc)
    except (OSError, subprocess.SubprocessError):
        status, evidence = "unknown", "실행 상태나 파일을 읽지 못했습니다."
    print(json.dumps({"schema_version": 1, "code": CODE,
                      "status": "pass" if status == "pass" else "fail",
                      "evidence": evidence[:1024]}, ensure_ascii=False))
    return {"pass": 0, "fail": 1, "unknown": 2}[status]


sys.exit(report())
PY
