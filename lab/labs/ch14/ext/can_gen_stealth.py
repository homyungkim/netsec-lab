#!/usr/bin/env python3
"""과제 14-1 풀이: can_gen.py에 정상 주기를 지키는 끼워 넣기(--stealth)를 더한 것.
정상 ECU 세 개가 주기적으로 프레임을 보내고, --inject를 주면 5초부터 2초 동안
공격자가 속도 프레임(0x1A0)을 1ms마다 끼워 넣는다(진단 포트에 꽂은 장치를 가정).
--stealth를 주면 5~7초의 정상 속도 프레임마다 0.1ms 뒤에 값 0짜리 프레임을 하나씩 끼운다.
사용: python3 can_gen_stealth.py [--inject|--stealth] [-o 파일]"""
import argparse, os, random
p = argparse.ArgumentParser(); p.add_argument("--inject", action="store_true"); p.add_argument("--stealth", action="store_true"); p.add_argument("-o")
a = p.parse_args()
out = a.o or ("/captures/ch14/can-stealth.log" if a.stealth else "/captures/ch14/can-attack.log" if a.inject else "/captures/ch14/can-normal.log")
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
if a.stealth:   # 정상 주기(20ms)를 지키며 값만 0으로. 정상 프레임 직후 0.1ms에 끼워 넣는다
    for (ft, cid, data) in list(frames):
        if cid == 0x1A0 and 5.0 <= ft < 7.0:
            frames.append((ft + 0.0001, 0x1A0, (0).to_bytes(2, "big") + bytes(6)))
frames.sort()
with open(out, "w") as f:
    for t, cid, data in frames:
        f.write(f"({T0 + t:.6f}) vcan0 {cid:03X}#{data.hex().upper()}\n")
print(f"[ch14] {len(frames)}개 프레임 저장: {out}")
