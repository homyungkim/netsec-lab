#!/usr/bin/env python3
"""실습 13 1부: 프레임 간격으로 CAN 끼워 넣기를 찾는다.
정상 기록에서 ID마다 간격의 중앙값을 배우고, 검사할 기록에서 0.1초 창마다
그 ID의 프레임 수가 기대치의 3배를 넘으면 경보를 낸다.
사용: python3 can_detect.py 정상.log 검사.log"""
import sys, re, statistics, collections
def load(fn):
    out = []
    for line in open(fn):
        m = re.match(r"\(([\d.]+)\) \S+ ([0-9A-F]{3})#([0-9A-F]*)", line)
        if m: out.append((float(m.group(1)), int(m.group(2), 16), bytes.fromhex(m.group(3))))
    return out
base, test = load(sys.argv[1]), load(sys.argv[2])
period = {}
for cid in sorted({c for _, c, _ in base}):
    ts = [t for t, c, _ in base if c == cid]
    period[cid] = statistics.median(b - a for a, b in zip(ts, ts[1:]))
    print(f"학습: ID 0x{cid:03X} 주기 {period[cid]*1000:.1f}ms")
t0 = test[0][0]; win = collections.Counter()
for t, c, _ in test: win[(c, int((t - t0) / 0.1))] += 1
alerts = sorted((w, c, n) for (c, w), n in win.items() if c in period and n > 3 * (0.1 / period[c]))
for w, c, n in alerts[:3]:
    print(f"경보: {w*0.1:4.1f}초 창에서 ID 0x{c:03X} 프레임 {n}개 (기대 {0.1/period[c]:.0f}개)")
print(f"경보 창 {len(alerts)}개" + (f", 처음 {alerts[0][0]*0.1:.1f}초 마지막 {alerts[-1][0]*0.1:.1f}초" if alerts else ""))
