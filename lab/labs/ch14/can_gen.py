#!/usr/bin/env python3
"""실습 14 1부: 차량 CAN 버스 기록 파일(candump 형식)을 만든다.
정상 ECU 세 개가 주기적으로 프레임을 보내고, --inject를 주면 5초부터 2초 동안
공격자가 속도 프레임(0x1A0)을 1ms마다 끼워 넣는다(진단 포트에 꽂은 장치를 가정).
사용: python3 can_gen.py [--inject] [-o 파일]"""
import argparse, os, random
p = argparse.ArgumentParser(); p.add_argument("--inject", action="store_true"); p.add_argument("-o")
a = p.parse_args()
out = a.o or ("/captures/ch14/can-attack.log" if a.inject else "/captures/ch14/can-normal.log")
os.makedirs(os.path.dirname(out), exist_ok=True)
random.seed(13)
T0 = 1764201600.0          # 2025-11-27 00:00:00 UTC, 기록 시작 시각(가상)
DUR = 10.0
ecus = [(0x0C9, 0.010, "rpm"), (0x1A0, 0.020, "speed"), (0x2B0, 0.100, "door")]
frames = []
for cid, period, kind in ecus:
    t = random.uniform(0, period)
    while t < DUR:
        if kind == "rpm":   v = int(2000 + 300 * random.random()); data = v.to_bytes(2, "big") + bytes(6)
        elif kind == "speed": v = int(6000 + 50 * random.random()); data = v.to_bytes(2, "big") + bytes(6)  # 0.01km/h 단위, 약 60km/h
        else: data = bytes([0x00] * 8)
        frames.append((t + random.gauss(0, 0.0003), cid, data))
        t += period
if a.inject:
    t = 5.0
    while t < 7.0:
        frames.append((t, 0x1A0, (0).to_bytes(2, "big") + bytes(6)))   # 속도 0km/h 위조
        t += 0.001
frames.sort()
with open(out, "w") as f:
    for t, cid, data in frames:
        f.write(f"({T0 + t:.6f}) vcan0 {cid:03X}#{data.hex().upper()}\n")
print(f"[ch14] {len(frames)}개 프레임 저장: {out}")
