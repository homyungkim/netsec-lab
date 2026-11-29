#!/bin/sh
# 실습 15: 피벗. 의심 호스트 하나를 정해 Zeek 로그에서 그 호스트가 한 일을 모은다.
# 라우터 컨테이너 안에서:  sh /lab/labs/ch15/pivot.sh 10.20.30.10
python3 - "${1:?호스트 IP를 주세요}" "${2:-/captures/zeek}" <<'PY'
import sys, collections, statistics, time
ip, base = sys.argv[1], sys.argv[2]
def rows(name):
    fields = None
    try:
        for line in open(f"{base}/{name}.log"):
            line = line.rstrip("\n")
            if line.startswith("#fields"): fields = line.split("\t")[1:]
            elif line and not line.startswith("#"): yield dict(zip(fields, line.split("\t")))
    except FileNotFoundError:
        return
hm = lambda t: time.strftime("%H:%M:%S", time.gmtime(float(t)))
print(f"== {ip} 가 물어본 이름 (dns.log)")
q = collections.Counter(r["query"] for r in rows("dns") if r["id.orig_h"] == ip)
for name, n in q.most_common(8): print(f"{n:6d}  {name}")
print(f"== {ip} 에서 실습실 밖(외부망)으로 나간 연결 (conn.log)")
out = collections.defaultdict(list)
for r in rows("conn"):
    if r["id.orig_h"] == ip and r["id.resp_h"].startswith("203.0.113."):
        out[(r["id.resp_h"], r["id.resp_p"])].append(r)
for (h, p), rs in sorted(out.items(), key=lambda kv: -len(kv[1])):
    ts = sorted(float(r["ts"]) for r in rs)
    up = sum(int(r["orig_bytes"]) for r in rs if r["orig_bytes"].isdigit())
    gap = statistics.median(b - a for a, b in zip(ts, ts[1:])) if len(ts) > 2 else 0
    print(f"{len(rs):6d}회  {h}:{p}  첫 {hm(ts[0])}  끝 {hm(ts[-1])}  보낸 바이트 {up}  간격 중앙값 {gap:.1f}s")
print(f"== {ip} 의 TLS 서버 이름 (ssl.log)")
s = collections.Counter((r["server_name"], r["id.resp_h"]) for r in rows("ssl") if r["id.orig_h"] == ip)
for (sn, h), n in s.most_common(5): print(f"{n:6d}  {sn}  ({h})")
print(f"== {ip} 의 HTTP 요청 (http.log)")
for r in rows("http"):
    if r["id.orig_h"] == ip:
        print(f"  {hm(r['ts'])}  {r['method']:4s} {r['host']}{r['uri']}  요청 본문 {r['request_body_len']}바이트")
PY
