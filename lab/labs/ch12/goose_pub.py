"""실습 12 ied1: 보호 계전기가 '트립 없음' 상태를 GOOSE로 1초마다 알린다.

사용: python3 goose_pub.py [--secs 30] [--auth]
--auth를 주면 환경 변수 GOOSE_KEY의 키로 프레임 끝에 HMAC 태그를 붙인다.
"""
import argparse, sys, time
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import *

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=30)
ap.add_argument("--auth", action="store_true")
a = ap.parse_args()
key = env_key() if a.auth else None
if a.auth and not key:
    sys.exit("GOOSE_KEY가 없다. 이 컨테이너에는 키를 주지 않았다.")
ifc = iface_for("10.80.0."); s = raw_socket(ifc); src = mac_of(ifc)
st, sq = 1, 0
end = time.time() + a.secs
while time.time() < end:
    s.send(build_frame(src, st, sq, False, key))
    sq += 1
    time.sleep(1)
print(f"[ied1] GOOSE {sq}개 보냄 (stNum={st}, 트립 없음{', 인증 태그 붙임' if key else ''})")
