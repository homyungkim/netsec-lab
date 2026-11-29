#!/usr/bin/env bash
# 실습 15: 상관 분석. 보전한 PCAP을 Suricata와 Zeek로 다시 돌려 두 도구의 기록에 Community ID를 붙이고,
# 같은 ID로 경보와 연결 기록을 한 줄로 잇는다. 원본이 아니라 evidence 사본만 읽는다.
#   bash labs/ch15/correlate.sh
cd "$(dirname "$0")/../.."
x() { docker compose exec -T "$@"; }
e=/captures/ch15/evidence; o=/captures/ch15/offline
x router sh -c "rm -rf $o; mkdir -p $o/zeek $o/suricata"
x zeek sh -c "cd $o/zeek && zeek -C -r $e/intrusion.pcap local policy/protocols/conn/community-id-logging"
x suricata suricata -r $e/intrusion.pcap -k none -S /lab-rules/local.rules -l $o/suricata \
  --set outputs.1.eve-log.community-id=true --set "vars.address-groups.HOME_NET=[198.51.100.0/24,10.20.30.0/24]" >/dev/null 2>&1
x router python3 - <<'PY'
import json, collections
o = "/captures/ch15/offline"
conn, fields = {}, None
for line in open(f"{o}/zeek/conn.log"):
    line = line.rstrip("\n")
    if line.startswith("#fields"): fields = line.split("\t")[1:]
    elif line and not line.startswith("#"):
        r = dict(zip(fields, line.split("\t"))); conn[r["community_id"]] = r
alerts = [json.loads(l) for l in open(f"{o}/suricata/eve.json")]
alerts = [a for a in alerts if a.get("event_type") == "alert"]
hit = sum(1 for a in alerts if a.get("community_id") in conn)
print(f"Suricata 경보 {len(alerts)}건 가운데 Zeek 연결 기록과 Community ID가 맞는 것 {hit}건")
seen = set()
for a in alerts:
    if a["alert"]["signature_id"] != 1000004 or a["community_id"] in seen: continue
    seen.add(a["community_id"]); c = conn.get(a["community_id"], {})
    print(f'{a["community_id"]}  {a["src_ip"]}->{a["dest_ip"]}:{a["dest_port"]}  sid {a["alert"]["signature_id"]}  '
          f'zeek uid {c.get("uid","-")}  {c.get("service","-")}  {c.get("orig_bytes","-")}/{c.get("resp_bytes","-")}바이트')
PY
