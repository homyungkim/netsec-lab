#!/bin/sh
# 실습 3: DMZ 웹 서버가 내부 CA의 ACME 포트(9000)에만 접속할 수 있도록 구멍을 하나 낸다.
# 기본 정책은 DMZ -> 내부망 전면 차단이므로, 이 규칙이 없으면 인증서 발급이 시간 초과로 실패한다.
# 이 실패를 먼저 겪어 보고 규칙을 넣는 것이 실습의 한 단계다.
#   docker compose exec router sh /lab/labs/ch03/fw-allow-ca.sh
nft insert rule inet lab forward iifname "dmz0" oifname "int0" \
    ip saddr 198.51.100.10 ip daddr 10.20.30.30 tcp dport 9000 accept
nft list chain inet lab forward | grep 9000
