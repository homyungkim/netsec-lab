#!/usr/bin/env bash
# 실습 3 확인: ACME 발급, HTTPS 응답, 짧은 수명, 갱신
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
C="-f compose.yaml -f labs/ch03/compose.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d >/dev/null 2>&1
docker compose restart dns >/dev/null 2>&1
for i in $(seq 1 30); do d ca-net curl -s --noproxy '*' -k https://10.20.30.30:9000/health 2>/dev/null | grep -q ok && break; sleep 2; done
d ca-net curl -s --noproxy '*' -k https://10.20.30.30:9000/health | grep -q ok && ok "사설 CA 동작" || ng "사설 CA 응답 없음"
d router sh /lab/labs/ch03/fw-allow-ca.sh >/dev/null && ok "DMZ 웹 -> 내부 CA:9000 허용 규칙 추가" || ng "방화벽 규칙 추가 실패"
d acme-client certbot certonly --non-interactive --agree-tos -m admin@hanbit.test \
  --server https://ca.corp.hanbit.test:9000/acme/acme/directory \
  --webroot -w /var/www/acme -d www.hanbit.test >/tmp/ch03-certbot.log 2>&1 \
  && ok "ACME http-01로 인증서 발급" || ng "인증서 발급 실패 (/tmp/ch03-certbot.log)"
d web sh -c 'cp /lab-ch03/tls.conf /etc/nginx/conf.d/tls.conf && nginx -s reload' >/dev/null 2>&1; sleep 1
docker compose $C cp ca:/home/step/certs/root_ca.crt /tmp/ch03-root.crt >/dev/null 2>&1
docker compose $C cp /tmp/ch03-root.crt attacker:/tmp/root.crt >/dev/null 2>&1
d attacker curl -s --noproxy '*' --cacert /tmp/root.crt --resolve www.hanbit.test:443:198.51.100.10 https://www.hanbit.test/ | grep -q 한빛상사 \
  && ok "외부망에서 사설 루트로 HTTPS 검증 성공" || ng "HTTPS 검증 실패"
days=$(d attacker sh -c "echo | openssl s_client -connect 198.51.100.10:443 -servername www.hanbit.test 2>/dev/null | openssl x509 -noout -enddate" | cut -d= -f2)
[ -n "$days" ] && ok "인증서 만료 시각: $days (ACME 기본 수명 24시간)" || ng "인증서 만료 시각 확인 실패"
serial() { d attacker sh -c "echo | openssl s_client -connect 198.51.100.10:443 -servername www.hanbit.test 2>/dev/null | openssl x509 -noout -serial"; }
s1=$(serial)
d acme-client certbot renew --force-renewal --no-random-sleep-on-renew >/tmp/ch03-renew.log 2>&1
d web nginx -s reload >/dev/null 2>&1; sleep 1
s2=$(serial)
[ -n "$s1" ] && [ "$s1" != "$s2" ] && ok "갱신 뒤 일련번호가 바뀜 ($s1 -> $s2)" || ng "갱신 확인 실패 (/tmp/ch03-renew.log)"
# --- 추천 실습: 장악한 내부 호스트가 인증서를 받아 본다 ---
docker compose $C up -d rogue rogue-acme >/dev/null 2>&1
docker compose restart dns >/dev/null 2>&1; sleep 2
for i in $(seq 1 15); do d rogue curl -s --noproxy '*' -k https://10.20.30.30:9000/health 2>/dev/null | grep -q ok && break; sleep 1; done
rm_cert() { d rogue-acme sh -c "rm -rf /etc/letsencrypt/live/$1 /etc/letsencrypt/archive/$1 /etc/letsencrypt/renewal/$1.conf"; }
acme() { d rogue-acme sh -c "certbot certonly --standalone -n --agree-tos -m r@intra.hanbit.test --server https://ca.corp.hanbit.test:9000/acme/acme/directory --cert-name $1 -d $1 2>&1"; }
rm_cert intra.hanbit.test; acme intra.hanbit.test
d rogue-acme sh -c 'openssl x509 -in /etc/letsencrypt/live/intra.hanbit.test/fullchain.pem -noout -issuer 2>/dev/null' | grep -q "Hanbit Lab CA" \
  && ok "공격: rogue가 자기 이름(intra.hanbit.test)으로 신뢰 인증서를 받음" || ng "rogue 인증서 발급 실패"
rm_cert www.hanbit.test; acme www.hanbit.test || true
if d rogue-acme test -f /etc/letsencrypt/live/www.hanbit.test/fullchain.pem; then ng "rogue가 남의 이름 www.hanbit.test를 받아 버림"; else ok "rogue는 남의 이름(www.hanbit.test)은 받지 못함"; fi
# 방어: 발급 이름 허용 목록
bash instructor/ch03/name-policy.sh apply >/dev/null 2>&1
for i in $(seq 1 20); do d rogue curl -s --noproxy '*' -k https://10.20.30.30:9000/health 2>/dev/null | grep -q ok && break; sleep 1; done
rm_cert intra.hanbit.test
if acme intra.hanbit.test 2>&1 | grep -qi "will not issue"; then ok "방어: 허용 목록을 걸면 CA가 intra.hanbit.test 발급을 거부"; else ng "이름 정책이 intra를 막지 못함"; fi
rm_cert www.hanbit.test; acme www.hanbit.test
d rogue-acme test -f /etc/letsencrypt/live/www.hanbit.test/fullchain.pem \
  && ng "정책 적용 후 rogue가 www를 받아 버림" || ok "정책 적용 뒤에도 rogue는 www를 못 받음"
bash instructor/ch03/name-policy.sh restore >/dev/null 2>&1

summary
