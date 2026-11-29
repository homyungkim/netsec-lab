#!/usr/bin/env bash
# 기본 실습실 점검 스크립트 (실습 1 확인 단계)
# 사용법: 실습실 폴더에서  bash checks/base.sh
# 결과는 항목마다 [통과]/[실패]로 찍히고, 실패가 하나라도 있으면 종료 코드 1을 돌려준다.

set -u
pass=0; fail=0
ok()  { echo "[통과] $1"; pass=$((pass+1)); }
ng()  { echo "[실패] $1"; fail=$((fail+1)); }
x()   { docker compose exec -T "$@" ; }

echo "== 1. 컨테이너 상태"
for s in router suricata zeek attacker extsvc web dns mail pc files; do
  st=$(docker compose ps --format '{{.State}}' "$s" 2>/dev/null)
  [ "$st" = "running" ] && ok "$s 실행 중" || ng "$s 상태: ${st:-없음}"
done

echo "== 2. 허용돼야 하는 통신"
x attacker curl -s --noproxy '*' -m 5 -o /dev/null -w '%{http_code}' http://198.51.100.10/ | grep -q 200 \
  && ok "외부망 공격자 -> DMZ 웹(80)" || ng "외부망 공격자 -> DMZ 웹(80)"
x attacker dig +short +time=3 +tries=1 @198.51.100.11 www.hanbit.test | grep -q 198.51.100.10 \
  && ok "외부망 공격자 -> DMZ DNS 질의" || ng "외부망 공격자 -> DMZ DNS 질의"
x pc curl -s --noproxy '*' -m 5 -o /dev/null -w '%{http_code}' http://203.0.113.20/ | grep -q 200 \
  && ok "내부 PC -> 외부 서비스(인터넷 역할)" || ng "내부 PC -> 외부 서비스"
x pc curl -s --noproxy '*' -m 5 http://10.20.30.20:8080/budget-2027.txt | grep -q '사내' \
  && ok "내부 PC -> 내부 파일 서버" || ng "내부 PC -> 내부 파일 서버"
x pc sh -c "printf 'EHLO pc\r\nQUIT\r\n' | nc -w 3 198.51.100.12 25" | grep -q '^220' \
  && ok "내부 PC -> DMZ 메일(25)" || ng "내부 PC -> DMZ 메일(25)"

echo "== 3. 막혀야 하는 통신"
x attacker curl -s --noproxy '*' -m 4 http://10.20.30.20:8080/ >/dev/null 2>&1 \
  && ng "외부망 -> 내부망이 열려 있음" || ok "외부망 -> 내부망 차단"
x attacker nc -z -w 3 198.51.100.10 22 >/dev/null 2>&1 \
  && ng "외부망 -> DMZ 22번 포트가 열려 있음" || ok "외부망 -> DMZ 허용 외 포트 차단"
x web sh -c "wget -q -T 4 -O- http://10.20.30.20:8080/" >/dev/null 2>&1 \
  && ng "DMZ -> 내부망이 열려 있음" || ok "DMZ -> 내부망 차단"

echo "== 4. 실습실 밖으로 나가는 길이 없는지"
for s in attacker pc router; do
  x $s curl -s --noproxy '*' -m 4 -o /dev/null http://1.1.1.1/ >/dev/null 2>&1 \
    && ng "$s 에서 인터넷(1.1.1.1)에 닿음" || ok "$s 에서 인터넷 차단"
  x $s sh -c "ping -c1 -W2 8.8.8.8" >/dev/null 2>&1 \
    && ng "$s 에서 8.8.8.8 ping 응답" || ok "$s 에서 외부 ping 차단"
done

x attacker ping -c1 -W2 203.0.113.1 >/dev/null 2>&1 \
  && ng "공격자가 호스트 쪽 브리지(203.0.113.1)에 닿음" || ok "호스트 쪽 게이트웨이 없음(노트북으로 빠지는 길 없음)"

echo "== 5. 관측 센서"
x attacker ping -c 3 -i 0.3 198.51.100.10 >/dev/null 2>&1
x attacker dig +short @198.51.100.11 update-check.evil.test >/dev/null 2>&1
sleep 6
grep -q '"signature_id":1000001' captures/suricata/eve.json 2>/dev/null \
  && ok "Suricata가 외부 ICMP를 탐지(sid 1000001)" || ng "Suricata ICMP 경보 없음 (captures/suricata/eve.json)"
grep -q '"signature_id":1000004' captures/suricata/eve.json 2>/dev/null \
  && ok "Suricata가 모의 C2 도메인 질의를 탐지(sid 1000004)" || ng "Suricata DNS 경보 없음"
grep -q 'www.hanbit.test\|update-check.evil.test' captures/zeek/dns.log 2>/dev/null \
  && ok "Zeek dns.log 기록" || ng "Zeek dns.log 없음 (Zeek은 로그를 몇 초 단위로 내보낸다)"
[ -s captures/zeek/conn.log ] && ok "Zeek conn.log 기록" || ng "Zeek conn.log 없음"

echo
echo "통과 $pass / 실패 $fail"
[ "$fail" -eq 0 ]
