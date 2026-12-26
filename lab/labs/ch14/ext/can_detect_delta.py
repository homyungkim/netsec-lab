#!/usr/bin/env python3
"""과제 14-1 풀이: 차속(0x1A0)이 한 프레임 만에 물리적으로 불가능하게 바뀌면 경보한다.
사용: python3 can_detect_delta.py 검사.log"""
import re, sys
MAX_DECEL_KMH = 15          # 20ms 사이에 이보다 크게 바뀌면 불가능한 변화로 본다
prev, jerk = None, 0
for line in open(sys.argv[1]):
    m = re.match(r"\(([\d.]+)\) \S+ 1A0#([0-9A-F]*)", line)
    if not m:
        continue
    t, data = float(m.group(1)), bytes.fromhex(m.group(2))
    v = int.from_bytes(data[:2], "big") / 100.0
    if prev is not None and abs(v - prev) > MAX_DECEL_KMH:
        jerk += 1
        if jerk <= 2:
            print(f"변화량 경보: {t:.2f}초 차속 {prev:.0f} -> {v:.0f}km/h (한 프레임에 불가능)")
    prev = v
print(f"변화량 경보 {jerk}건")
