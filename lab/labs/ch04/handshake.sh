#!/bin/sh
# 실습 4: 공격자(외부망) 쪽에서 두 가지 키 교환으로 접속하고, 세션 키를 파일로 남긴다.
#   docker compose exec attacker sh /lab/labs/ch04/handshake.sh
# 남은 keys.log를 Wireshark의 TLS 설정(Pre-Master-Secret log filename)에 넣으면 암호문이 풀린다.
mkdir -p /captures/ch04
for g in X25519 X25519MLKEM768; do
  printf 'GET / HTTP/1.0\r\n\r\n' | openssl s_client -connect 198.51.100.10:443 \
     -servername www.hanbit.test -tls1_3 -groups "$g" \
     -keylogfile /captures/ch04/keys.log -ign_eof 2>/dev/null \
     | grep -E 'Negotiated TLS1.3 group|Protocol|Cipher is' | sed "s/^/[$g] /"
done
