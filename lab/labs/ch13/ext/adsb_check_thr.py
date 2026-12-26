#!/usr/bin/env python3
"""실습 13 3부: ADS-B 위치를 두 가지로 검증한다(수신 파일만 다룬다).
 (1) 움직임 검사: 같은 주소의 앞뒤 위치로 계산한 속력이 보고한 속력과 크게 다르면 경보.
 (2) 다변측량 검사: 메시지가 주장한 위치에서 수신국까지의 거리로 도착 시각 차이를 계산해,
     실제로 잰 차이와 비교한다. 1마이크로초(약 300m)를 넘게 어긋나면 경보.
사용: python3 adsb_check.py adsb-mlat.txt [--no-mlat]"""
import sys, collections
sys.path.insert(0, "/lab/labs/ch13")
import pyModeS as pms
import adsblib as L
use_mlat = "--no-mlat" not in sys.argv
THR = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--thr=")), 1000)
REF = (35.18, 128.94)
last, speed = {}, {}
alerts = collections.Counter(); seen = set()
for line in open(sys.argv[1]):
    if line.startswith("#") or not line.strip(): continue
    t, m, d21, d31 = line.split(); t, d21, d31 = float(t), int(d21), int(d31)
    d = pms.decode(m, reference=REF)
    if not d.get("crc_valid"): continue
    icao, tc = d["icao"], d.get("typecode")
    seen.add(icao)
    if tc == 19:
        speed[icao] = d["groundspeed"]; continue
    if not (tc and 9 <= tc <= 18): continue
    lat, lon, alt = d["latitude"], d["longitude"], d["altitude"]
    if icao in last and icao in speed:                                   # (1) 움직임 검사
        plat, plon, pt = last[icao]
        kt = L.nm(plat, plon, lat, lon) / (t - pt) * 3600
        if abs(kt - speed[icao]) > 100:
            alerts[icao, "움직임"] += 1
            if alerts[icao, "움직임"] == 1: print(f"{t:.0f} {icao} 움직임 경보: 위치로 계산한 속력 {kt:,.0f}kt, 보고한 속력 {speed[icao]}kt")
    if use_mlat:                                                          # (2) 다변측량 검사
        p = (lat, lon, alt * 0.3048)
        e = [L.dist(p, r) / L.C * 1e9 for r in L.RX]
        err = max(abs((e[1] - e[0]) - d21), abs((e[2] - e[0]) - d31))
        if err > THR:
            alerts[icao, "MLAT"] += 1
            if alerts[icao, "MLAT"] == 1: print(f"{t:.0f} {icao} 다변측량 경보: 주장한 위치와 도착 시각 차이가 {err/1000:.1f}µs 어긋남(약 {err*0.3:,.0f}m)")
    last[icao] = (lat, lon, t)
print("요약:", ", ".join(f"{i} {'정상' if not any(k[0]==i for k in alerts) else '/'.join(k[1]+' '+str(v)+'건' for k, v in alerts.items() if k[0]==i)}" for i in sorted(seen)))
