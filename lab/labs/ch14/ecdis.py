#!/usr/bin/env python3
"""실습 14 2부: 전자해도(ECDIS) 역할. UDP 10110에서 AIS 문장을 받아 선박별로 표시한다.
--check를 주면 두 가지 검사를 켠다.
 (1) 보낸 주소 검사: 브리지 LAN에서 AIS 문장을 보낼 수 있는 장비는 AIS 수신기(--allow) 하나다.
 (2) 움직임 검사: 같은 MMSI의 위치가 직전 보고에서 50노트를 넘는 속도로 움직였다면 의심한다.
사용: python3 ecdis.py [--secs 25] [--check] [--allow 10.70.0.10]"""
import argparse, socket, time, math
from pyais import decode
p = argparse.ArgumentParser(); p.add_argument("--port", type=int, default=10110); p.add_argument("--secs", type=float, default=25)
p.add_argument("--check", action="store_true"); p.add_argument("--allow", default="10.70.0.10")
a = p.parse_args()
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("0.0.0.0", a.port)); s.settimeout(0.5)
last, shown, alerts = {}, {}, 0
def nm(lat1, lon1, lat2, lon2):
    dy = (lat2 - lat1) * 60; dx = (lon2 - lon1) * 60 * math.cos(math.radians((lat1 + lat2) / 2)); return math.hypot(dx, dy)
t0 = time.time()
while time.time() - t0 < a.secs:
    try: data, (src, _) = s.recvfrom(2048)
    except socket.timeout: continue
    for line in data.decode(errors="replace").split():
        if not line.startswith("!AIVDM"): continue
        try: m = decode(line)
        except Exception: continue
        now = time.time(); flag = ""
        if a.check and src != a.allow:
            flag = f"경보: 허용되지 않은 송신 장비 {src}"
        elif a.check and m.mmsi in last:
            plat, plon, pt = last[m.mmsi]
            kn = nm(plat, plon, m.lat, m.lon) / max(now - pt, 0.5) * 3600
            if kn > 50: flag = f"경보: MMSI {m.mmsi}의 위치가 {kn:,.0f}노트로 움직였다(물리적으로 불가능)"
        if flag:
            alerts += 1; print(flag); continue
        if m.mmsi not in shown: print(f"표시: MMSI {m.mmsi} 위치 {m.lat:.4f}N {m.lon:.4f}E 속력 {m.speed}노트 (보낸 곳 {src})")
        shown[m.mmsi] = 1; last[m.mmsi] = (m.lat, m.lon, now)
print(f"[ch14] 화면의 선박 {len(shown)}척, 경보 {alerts}건")
