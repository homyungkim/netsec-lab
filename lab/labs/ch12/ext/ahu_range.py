#!/usr/bin/env python3
"""과제 12-3 풀이: ahu.py에 설정 온도의 허용 범위 검사(--range)를 더한 것.
아날로그 값 객체 1번이 실내 설정 온도다. 16칸 우선순위 배열을 갖고, 1번 칸부터 찾아
처음 나오는 NULL 아닌 값이 현재 값(present-value)이 된다. 모두 NULL이면 기본값(relinquish-default) 22.0°C.
  --allow 10.82.0.10  : 이 주소가 아닌 곳의 쓰기를 거부한다(관리 서버 허용 목록)
  --min-prio 8        : 이 번호보다 높은 우선순위(작은 번호)의 쓰기를 거부한다(생명 안전 칸 보호)
  --range             : 16~30°C 밖의 값을 거부한다
사용: python3 ahu_range.py [--secs 30] [--allow IP] [--min-prio N] [--range]"""
import argparse, socket, time, sys
sys.path.insert(0, "/lab/labs/ch12")
import bacnetlib as b

p = argparse.ArgumentParser(); p.add_argument("--secs", type=float, default=30)
p.add_argument("--allow"); p.add_argument("--min-prio", type=int)
p.add_argument("--range", action="store_true")   # 설정 온도 허용 범위(16~30°C) 밖의 쓰기를 거부
a = p.parse_args()
DEV, INST = 1201, 1
prio = [None] * 16
default = 22.0
def present():
    return next((v for v in prio if v is not None), default)

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
s.bind(("0.0.0.0", b.PORT)); s.settimeout(0.5)
print(f"[ahu] 장치 {DEV} 대기, 설정 온도 {present():.1f}°C", flush=True)
t0 = time.time()
while time.time() - t0 < a.secs:
    try: pkt, src = s.recvfrom(1500)
    except socket.timeout: continue
    r = b.parse(pkt)
    if not r: continue
    if r["kind"] == 1 and r["service"] == b.SVC_WHOIS:
        s.sendto(b.iam(DEV), src); print(f"[ahu] Who-Is ({src[0]}) -> I-Am 응답", flush=True); continue
    if r["kind"] != 0: continue
    if r["service"] == b.SVC_READ:
        vals = [b.app_null() if v is None else b.app_real(v) for v in prio] if r["prop"] == b.PROP["priority-array"] else [b.app_real(present())]
        name = "priority-array" if r["prop"] == b.PROP["priority-array"] else "present-value"
        s.sendto(b.complex_ack(r["invoke"], b.SVC_READ, INST, name, vals), src); continue
    if r["service"] == b.SVC_WRITE:
        v, pr, who = r["value"], r["priority"], src[0]
        why = ""
        if a.allow and who != a.allow: why = f"허용되지 않은 주소 {who}"
        elif a.min_prio and pr < a.min_prio: why = f"우선순위 {pr}번은 이 장치에서 쓸 수 없음"
        elif a.range and v is not None and not (16.0 <= v <= 30.0): why = f"설정 온도 {v:.1f}°C가 허용 범위(16~30°C) 밖"
        if why:
            s.sendto(b.error(r["invoke"], b.SVC_WRITE), src)
            print(f"[ahu] 쓰기 거부: {why} (값 {v}, 우선순위 {pr})", flush=True); continue
        before = present(); prio[pr - 1] = v; after = present()
        s.sendto(b.simple_ack(r["invoke"], b.SVC_WRITE), src)
        what = "해제(NULL)" if v is None else f"{v:.1f}°C"
        print(f"[ahu] 쓰기 수락: {who} 우선순위 {pr}번에 {what} -> 설정 온도 {before:.1f} -> {after:.1f}°C", flush=True)
print(f"[ahu] 종료, 설정 온도 {present():.1f}°C", flush=True)
