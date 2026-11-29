#!/usr/bin/env python3
"""실습 13 3부 자료 만들기(교수자용, 결과 파일 adsb-mlat.txt는 미리 만들어 둔다).
가상 항공기 두 대와 공격자가 지상에서 띄운 유령 항공기 한 대의 메시지를 만들고,
수신국 세 곳에 도착한 시각 차이(나노초)를 함께 적는다. 아무것도 송신하지 않는 합성 자료다.
  줄 형식: 시각  메시지  (수신국2-수신국1 도착 차, ns)  (수신국3-수신국1 도착 차, ns)
"""
import math, random, sys
sys.path.insert(0, "/lab/labs/ch13")
import adsblib as L
random.seed(13)
FT = 0.3048
def track(lat, lon, gs, trk, t):            # t초 뒤 위치 (평면 근사)
    d = gs * t / 3600 / 60
    return lat + d * math.cos(math.radians(trk)), lon + d * math.sin(math.radians(trk)) / math.cos(math.radians(lat))
planes = [  # 주소, 시작 위도, 경도, 고도 ft, 속력 kt, 방위
    ("7C0A01", 35.000, 128.700, 12000, 280, 45),
    ("7C0A02", 35.400, 129.300, 18000, 320, 225),
]
ghost = ("7C0AFF", 35.150, 128.800, 9000, 250, 90)
attacker = (35.050, 129.250, 10.0)           # 유령을 송신하는 지상 장비의 실제 위치
rows = []
def emit(t, msg, src):
    toa = [L.dist(src, r) / L.C * 1e9 + random.gauss(0, 30) for r in L.RX]
    rows.append((t, msg, round(toa[1] - toa[0]), round(toa[2] - toa[0])))
for s in range(0, 30):
    t = 1700000000.0 + s
    for icao, la, lo, alt, gs, trk in planes:
        lat, lon = track(la, lo, gs, trk, s)
        if icao == "7C0A02" and s >= 20:     # 20초부터: 같은 주소의 위치를 40해리 북쪽으로 옮긴 변조 메시지
            lat += 40 / 60
        src = (lat, lon, alt * FT) if not (icao == "7C0A02" and s >= 20) else attacker
        emit(t, L.position(icao, lat, lon, alt, s % 2), src)
        emit(t + 0.5, L.velocity(icao, gs, trk), src)
    icao, la, lo, alt, gs, trk = ghost
    lat, lon = track(la, lo, gs, trk, s)
    emit(t + 0.2, L.position(icao, lat, lon, alt, s % 2), attacker)
    emit(t + 0.7, L.velocity(icao, gs, trk), attacker)
rows.sort()
with open(sys.argv[1] if len(sys.argv) > 1 else "adsb-mlat.txt", "w") as f:
    f.write("# 실습 13 3부 합성 자료: 가상 항공기 7C0A01·7C0A02, 지상 송신 유령 7C0AFF (아무것도 송신하지 않고 계산으로 만든 값)\n")
    f.write("# 수신국 " + "  ".join(f"R{i+1} {r[0]} {r[1]} {r[2]:.0f}m" for i, r in enumerate(L.RX)) + "\n")
    f.write("# 시각  메시지  R2-R1(ns)  R3-R1(ns)\n")
    for t, m, d21, d31 in rows:
        f.write(f"{t:.1f} {m} {d21} {d31}\n")
print(f"{len(rows)}줄")
