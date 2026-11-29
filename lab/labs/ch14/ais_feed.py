#!/usr/bin/env python3
"""실습 14 2부: 선박 AIS 수신기 역할. 주변 선박 세 척의 위치 보고(AIS 메시지 1형)를
NMEA 0183 문장(!AIVDM)으로 만들어, 브리지 LAN의 ECDIS에 UDP로 보낸다.
현장의 AIS 장비도 이렇게 UDP로 문장을 뿌리는 경우가 많다.
사용: python3 ais_feed.py [--to 10.70.0.20] [--port 10110] [--secs 20]"""
import argparse, socket, time
from pyais.encode import encode_dict
p = argparse.ArgumentParser(); p.add_argument("--to", default="10.70.0.20"); p.add_argument("--port", type=int, default=10110); p.add_argument("--secs", type=float, default=20)
a = p.parse_args()
# 부산 북항 바깥 해역의 가상 선박 (MMSI, 위도, 경도, 속력 노트, 침로 도)
ships = [[440123001, 35.050, 129.100, 12.0, 45.0], [440123002, 35.020, 129.150, 9.0, 300.0], [440123003, 35.080, 129.180, 0.1, 0.0]]
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
t0 = time.time(); n = 0
import math
while time.time() - t0 < a.secs:
    for sh in ships:
        mmsi, lat, lon, sog, cog = sh
        for line in encode_dict({"type": 1, "mmsi": mmsi, "lat": lat, "lon": lon, "speed": sog, "course": cog, "status": 0}, radio_channel="A", talker_id="AIVDM"):
            s.sendto((line + "\r\n").encode(), (a.to, a.port)); n += 1
        # 2초 동안 움직인 거리만큼 위치를 옮긴다 (1노트 = 1해리/시간, 위도 1도 = 60해리)
        d = sog * 2 / 3600 / 60
        sh[1] += d * math.cos(math.radians(cog)); sh[2] += d * math.sin(math.radians(cog)) / math.cos(math.radians(lat))
    time.sleep(2)
print(f"[ch14] AIS 문장 {n}개를 {a.to}:{a.port}로 보냈습니다.")
