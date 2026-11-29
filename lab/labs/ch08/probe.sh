#!/usr/bin/env bash
# 실습 8: 세 경로의 접속 결과를 찍는다. 200이면 닿음, 000이면 막힘(3초 시간 초과).
cd "$(dirname "$0")"
code() { kubectl -n shop exec "$1" -- sh -c "curl -s -m 3 -o /dev/null -w '%{http_code}' http://$2/ || true" 2>/dev/null; }
printf '%-22s %s\n' "intruder -> backend" "$(code intruder backend)"
printf '%-22s %s\n' "intruder -> db"      "$(code intruder db)"
printf '%-22s %s\n' "backend  -> db"      "$(kubectl -n shop exec backend -- sh -c "wget -q -T 3 -O /dev/null http://db/ && echo 200 || echo 000" 2>/dev/null)"
printf "%-22s %s\\n" "intruder -> metadata" "$(code intruder metadata)"
