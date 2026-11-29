#!/usr/bin/env bash
# 실습 15: 모의 침해 대응 훈련. 교수자가 실행하고, 학생은 관제 요원으로서 결과만 본다.
# 9장의 침투 시나리오에 5장의 TLS 비콘을 겹쳐, 훈련 내내 C2 통신이 이어지게 한다.
# 그 위에 외부에서 DMZ를 두드리는 잡음(ICMP, 로그인 페이지 대입)을 깔아 진짜 사건을 경보 더미 속에 묻는다.
#   bash labs/ch15/drill.sh
cd "$(dirname "$0")/../.."
x() { docker compose exec -T "$@"; }
docker compose -f compose.yaml -f labs/ch05/compose.yaml up -d extsvc-tls >/dev/null 2>&1; sleep 2
( { sleep 20; x pc sh /lab/labs/ch05/beacon.sh 30 4; } >/dev/null 2>&1 & )   # 9장 시나리오가 update.sh를 받은 뒤 비콘이 시작된다
( x attacker sh -c 'for h in 10 11 12; do ping -c 15 -i 0.4 198.51.100.$h; done' >/dev/null 2>&1 & )
( x attacker sh -c 'for i in $(seq 1 60); do curl -s --noproxy "*" -m 2 -o /dev/null "http://198.51.100.10/login?user=admin$i"; sleep 1; done' >/dev/null 2>&1 & )
bash labs/ch09/intrusion.sh >/dev/null
echo "[훈련] 시나리오 재생 완료. 비콘은 1분 넘게 더 이어진다."
