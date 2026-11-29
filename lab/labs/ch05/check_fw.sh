#!/usr/bin/env bash
# 실습 5 8단계 확인: 내부망 출구 허용 목록이 걸렸는지 본다.
#  - 학생 규칙(labs/ch05/egress.nft)을 올린다. 없고 교수자 자료가 있으면 모범 답안(instructor/ch05/egress.nft)을 올린다.
#  - 내부 PC에서 외부 4444번(리버스 셸 흉내)은 막히고, 외부 웹 80번과 DMZ 웹은 열려 있어야 한다.
# 기본 정책으로 돌리려면 bash scripts/lab.sh reset 을 쓴다.
cd "$(dirname "$0")/../.." && . checks/lib.sh
if ! x router nft list chain inet lab forward | grep -q LAB-INT-EGRESS; then
  f=labs/ch05/egress.nft; [ -f "$f" ] || f=instructor/ch05/egress.nft
  if [ -f "$f" ]; then x router nft -f "/lab/$f" && echo "    적용: $f"; else echo "    labs/ch05/egress.nft가 없습니다. 따라 하기 8단계에서 파일을 만든 뒤 다시 실행하세요."; fi
fi
x -d extsvc sh -c 'nc -lk 4444 >/dev/null'; sleep 1
x pc nc -z -w 2 203.0.113.20 4444 >/dev/null 2>&1 && ng "외부 4444번 연결이 아직 열려 있음" || ok "내부 PC -> 외부 4444번 차단"
c=$(x pc curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://203.0.113.20/)
[ "$c" = 200 ] && ok "내부 PC -> 외부 웹 80번 허용 (HTTP $c)" || ng "외부 웹 80번 막힘 ($c)"
c=$(x pc curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://198.51.100.10/)
[ "$c" = 200 ] && ok "내부 PC -> DMZ 웹 허용, 응답은 상태 추적으로 돌아옴 (HTTP $c)" || ng "DMZ 웹 막힘 ($c)"
n=$(x router nft list chain inet lab forward | awk '/LAB-INT-EGRESS/{for(i=1;i<=NF;i++) if($i=="packets") print $(i+1)}')
[ "${n:-0}" -gt 0 ] && ok "LAB-INT-EGRESS 규칙 카운터 ${n}패킷" || ng "차단 카운터가 0"
x attacker nc -z -w 2 10.20.30.10 22 >/dev/null 2>&1 && ng "외부 -> 내부 PC 새 연결이 열림" || ok "외부 -> 내부 PC 새 연결은 여전히 차단"
summary
