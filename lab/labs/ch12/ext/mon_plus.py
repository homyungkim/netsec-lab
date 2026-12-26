"""과제 12-1 풀이: stNum 도약에 더해 발행자 MAC과 stNum 역행까지 보는 GOOSE 감시기.

세 가지를 본다. (1) stNum이 한 번에 크게 뜀 (2) 같은 제어 블록의 발행자 MAC이 처음과 다름
(3) 이미 본 값보다 작은 stNum이 다시 나타남.
사용: python3 mon_plus.py [--secs 20] [--jump 10]
"""
import argparse, sys, socket, time
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import *

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=20)
ap.add_argument("--jump", type=int, default=10)
a = ap.parse_args()
ifc = iface_for("10.80.0."); s = raw_socket(ifc); s.settimeout(0.5)
last, owner = {}, {}          # 제어 블록마다 지금까지 가장 큰 stNum, 처음 본 발행자 MAC
alerts = 0; end = time.time() + a.secs

def alert(msg):
    global alerts
    alerts += 1
    print(f"[감시+] {msg}", flush=True)

while time.time() < end:
    try:
        d = parse_frame(s.recv(2048))
    except socket.timeout:
        continue
    if not d or "gocb" not in d or "st" not in d:
        continue
    g, st, src = d["gocb"], d["st"], d["src"]
    owner.setdefault(g, src)
    if src != owner[g]:
        alert(f"발행자 MAC 바뀜: {g} {owner[g]} -> {src} (stNum={st})")
    if g in last and st - last[g] > a.jump:
        alert(f"stNum 비정상 도약: {g} {last[g]} -> {st} (보낸 MAC {src})")
    if g in last and st < last[g]:
        alert(f"stNum 역행: {g} {last[g]} -> {st} (보낸 MAC {src})")
    last[g] = max(last.get(g, st), st)
print(f"[감시+] 경보 {alerts}건")
