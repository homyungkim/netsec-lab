#!/bin/sh
# 실습 3 공격: 장악한 내부 호스트(rogue)가 사설 CA에서 인증서를 받아 본다.
#   docker compose $C exec rogue-acme sh /lab/labs/ch03/rogue-issue.sh
#
# rogue-acme 컨테이너는 rogue(10.20.30.66)와 네트워크 네임스페이스를 공유한다.
# certbot --standalone 은 확인 파일을 받으려고 rogue의 80번 포트를 스스로 연다.
# CA는 요청받은 이름을 DNS로 찾아가 그 80번에서 토큰을 읽는다.
set -e
SRV="https://ca.corp.hanbit.test:9000/acme/acme/directory"
req() {   # req <도메인>
  echo "=== $1 인증서 신청"
  # 앞서 받은 같은 이름의 인증서가 남아 있으면 certbot이 새로 신청하지 않으므로 먼저 지운다.
  # (허용 목록을 건 뒤 다시 실행할 때 거부 결과를 보려면 필요하다. 2026-12-01 노트북 재현)
  certbot delete --cert-name "$1" --non-interactive >/dev/null 2>&1 || true
  certbot certonly --standalone --non-interactive --agree-tos -m rogue@intra.hanbit.test \
    --server "$SRV" --cert-name "$1" -d "$1" 2>&1 | \
    grep -iE "Successfully received|not a FQDN|Timeout|Connection refused|unauthorized|not finalized|will not issue|forbidden|Problem|rejected|NXDOMAIN|Some challenges|error|failed" | head -5
}
# ① 공격자가 장악한 자기 이름: 성공한다. 내부 CA에 닿기만 하면 신뢰받는 인증서가 나온다.
req intra.hanbit.test || true
echo
# ② 남의 이름(진짜 웹 서버): 실패한다. CA는 www.hanbit.test의 진짜 주소(198.51.100.10)에서
#    토큰을 찾는데, rogue는 그 서버를 조작할 수 없다.
req www.hanbit.test || true
echo
echo "=== rogue가 받은 인증서"
ls /etc/letsencrypt/live 2>/dev/null | grep -v README || echo "(없음)"
