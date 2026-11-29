"""실습 12 (학생 작성): GOOSE 감시기. stNum이 한 번에 크게 뛰면 경보한다.

정상 보호 계전기는 상태가 바뀔 때 stNum을 1씩 올린다. 위조 트립은 구독자가
낡은 프레임으로 버리지 않게 하려고 stNum을 한꺼번에 크게 올린다(goose_spoof.py).
그 비정상 도약을 잡는다.
사용: python3 goose_monitor.py [--secs 20] [--jump 10]
"""
import argparse, sys, socket
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import *

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=20)
ap.add_argument("--jump", type=int, default=10)   # 이보다 크게 뛰면 경보
a = ap.parse_args()
ifc = iface_for("10.80.0."); s = raw_socket(ifc); s.settimeout(0.5)
import time
last = {}; alerts = 0; end = time.time() + a.secs
while time.time() < end:
    try:
        d = parse_frame(s.recv(2048))
    except socket.timeout:
        continue
    if not d or "gocb" not in d or "st" not in d:
        continue
    g = d["gocb"]; st = d["st"]
    # TODO: 직전 stNum(last[g])보다 a.jump 넘게 뛰면 경보를 낸다.
    #       힌트: g가 last에 있고 st - last[g] > a.jump 이면 alerts += 1 하고 한 줄 찍는다.
    if False:   # <- 이 조건을 고쳐라
        alerts += 1
        print(f"[감시] stNum 비정상 도약: {g} {last[g]} -> {st} (보낸 MAC {d['src']})")
    last[g] = max(last.get(g, st), st)
print(f"[감시] 경보 {alerts}건")
