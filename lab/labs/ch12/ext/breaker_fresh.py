"""과제 12-2 풀이: breaker.py에 시각 검사(--fresh)를 더한 것.

PDU의 t 칸(84) 앞 4바이트(초)를 읽어, 지금 시각과 --fresh초 넘게 벌어진 프레임을 폐기한다.
t는 HMAC이 보호하는 PDU 안에 있으므로, 공격자가 t만 고치면 태그가 맞지 않는다.
사용: python3 breaker_fresh.py [--secs 20] [--auth] [--fresh 2]
"""
import argparse, sys, time, socket
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import *
from gooselib import _read_tlv

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=20)
ap.add_argument("--auth", action="store_true")
ap.add_argument("--fresh", type=float, default=0)     # 허용할 시각 차이(초). 0이면 검사하지 않는다
a = ap.parse_args()
key = env_key() if a.auth else None
if a.auth and not key:
    sys.exit("GOOSE_KEY가 없다.")
def pdu_time(pdu):
    """goosePdu에서 t 칸의 초(정수)를 꺼낸다."""
    _, body, _ = _read_tlv(pdu, 0)
    i = 0
    while i < len(body):
        t, v, i = _read_tlv(body, i)
        if t == 0x84:
            return int.from_bytes(v[:4], "big")
    return 0

ifc = iface_for("10.80.0."); s = raw_socket(ifc); s.settimeout(0.5)
state, last_st = "닫힘", None
n = changes = stale = bad = old = 0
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
    age = time.time() - pdu_time(d["pdu"])
    if a.fresh and abs(age) > a.fresh:
        old += 1
        if old == 1:
            print(f"[brk] 낡은 시각: stNum={d['st']} 프레임의 시각이 {age:.0f}초 전이라 버림")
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
print(f"[brk] 받은 GOOSE {n}개, 상태 변경 {changes}건, 낡은 것으로 무시 {stale}개, 인증 실패 {bad}개, 시각 초과 {old}개, 차단기 {state}")
