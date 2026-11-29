#!/bin/sh
# 실습 5: 내부 PC가 감염됐다고 가정하고, 일정한 간격으로 외부 서버에 TLS로 접속한다(비콘).
#   docker compose exec pc sh /lab/labs/ch05/beacon.sh 8 3     # 8번, 3초 간격
n=${1:-8}; gap=${2:-3}
i=0
while [ $i -lt $n ]; do
  echo | openssl s_client -connect 203.0.113.20:443 -servername update-check.evil.test -tls1_3 >/dev/null 2>&1
  i=$((i+1)); sleep "$gap"
done
echo "[pc] 비콘 $n회 전송 완료"
