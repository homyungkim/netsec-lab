"""실습 12 brk: 차단기 IED. ied1의 GOOSE를 구독해 트립이 오면 차단기를 연다.

사용: python3 breaker.py [--secs 20] [--auth]
기본 동작은 구독자의 흔한 규칙을 따른다. 상태 번호(stNum)가 지금보다 크면 새 사건으로 받고,
같으면 재전송, 작으면 낡은 것으로 보고 무시한다. 보낸 쪽은 확인하지 않는다.
--auth를 주면 GOOSE_KEY로 HMAC 태그를 확인하고, 맞지 않으면 버린다.
"""
import argparse, sys, time, socket
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import *

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=20)
ap.add_argument("--auth", action="store_true")
a = ap.parse_args()
key = env_key() if a.auth else None
if a.auth and not key:
    sys.exit("GOOSE_KEY가 없다.")
ifc = iface_for("10.80.0."); s = raw_socket(ifc); s.settimeout(0.5)
state, last_st = "닫힘", None
n = changes = stale = bad = 0
end = time.time() + a.secs
while time.time() < end:
    try:
        d = parse_frame(s.recv(2048))
    except socket.timeout:
        continue
    if not d or d.get("gocb") != GOCB:
        continue
    n += 1
    if key and not check_tag(d, key):
        bad += 1
        if bad == 1:
            print(f"[brk] 인증 실패: {d['src']}가 보낸 stNum={d['st']} 프레임을 버림")
        continue
    if last_st is None or d["st"] > last_st:
        if last_st is not None:
            changes += 1
        last_st = d["st"]
        new = "열림" if d["trip"] else "닫힘"
        if new != state:
            print(f"[brk] stNum={d['st']} 트립={d['trip']} → 차단기 {new} (보낸 MAC {d['src']})")
            state = new
    elif d["st"] < last_st:
        stale += 1
print(f"[brk] 받은 GOOSE {n}개, 상태 변경 {changes}건, 낡은 것으로 무시 {stale}개, 인증 실패 {bad}개, 차단기 {state}")
