#!/bin/sh
# 실습 15: 1차 분류(트리아지). Suricata 경보를 규칙별로 세고, 출발지·목적지 상위 쌍을 뽑는다.
# 라우터 컨테이너 안에서:  sh /lab/labs/ch15/triage.sh
eve=/captures/suricata/eve.json
echo "== 규칙별 경보 수"
jq -r 'select(.event_type=="alert") | "\(.alert.signature_id)\t\(.alert.signature)"' $eve | sort | uniq -c | sort -rn
echo "== 경보가 많은 출발지 -> 목적지"
jq -r 'select(.event_type=="alert") | "\(.src_ip) -> \(.dest_ip)"' $eve | sort | uniq -c | sort -rn | head -5
echo "== 의심 도메인을 물어본 내부 호스트"
jq -r 'select(.event_type=="dns" and .dns.type=="request") | select([.dns.queries[]?.rrname] | any(endswith("evil.test"))) | .src_ip' $eve 2>/dev/null | sort | uniq -c
