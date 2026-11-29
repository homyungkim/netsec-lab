#!/usr/bin/env python3
"""실습 13-1: 기록된 ADS-B 메시지를 해독한다 (pyModeS 3.x).
  python3 /lab/labs/ch13/adsb_decode.py /lab/labs/ch13/adsb-sample.txt
CRC가 맞는 메시지만 해석한다. 위치는 수신기 위치를 기준점으로 한 단일 메시지 해독을 쓴다
(기준점이 실제 위치에서 180해리 안에 있어야 한다). 파일의 '# receiver 위도 경도' 줄이 기준점이다.
"""
import sys
import pyModeS as pms

ref, rows = None, []
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# receiver"):
        lat, lon = line.split()[2:4]
        ref = (float(lat), float(lon))
    elif line.strip() and not line.startswith("#"):
        t, m = line.split()
        rows.append((float(t), m))

for t, m in rows:
    d = pms.decode(m, reference=ref)
    if not d.get("crc_valid"):
        print(f"{t:.1f} {d.get('icao')} CRC 불일치: 잡음이거나 변조된 메시지 -> 버림")
        continue
    tc, icao = d.get("typecode"), d["icao"]
    if tc is not None and 1 <= tc <= 4:
        print(f"{t:.1f} {icao} 식별: 편명 {d['callsign']}")
    elif tc is not None and 9 <= tc <= 18:
        pos = f", 위도 {d['latitude']:.5f} 경도 {d['longitude']:.5f}" if d.get("latitude") is not None else " (기준점 없음)"
        print(f"{t:.1f} {icao} 위치: 고도 {d['altitude']}ft{pos}")
    elif tc == 19:
        print(f"{t:.1f} {icao} 속도: {d['groundspeed']}kt, 방위 {d['track']:.1f}°, 상승률 {d['vertical_rate']}ft/min")
