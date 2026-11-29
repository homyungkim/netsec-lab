#!/usr/bin/env python3
"""실습 13 1부: SecOC 방식의 프레임 인증을 흉내 낸다.
송신 ECU와 수신 ECU가 나눠 가진 키로, (ID, 데이터, 신선도 카운터)에 대한 MAC을 계산해
앞 4바이트만 프레임에 싣는다. 실제 AUTOSAR SecOC는 주로 AES-CMAC을 쓰지만,
여기서는 표준 라이브러리의 HMAC-SHA256으로 같은 구조를 보인다.
사용: python3 secoc.py"""
import hmac, hashlib, os
KEY = bytes.fromhex("2b7e151628aed2a6abf7158809cf4f3c")
def tag(key, cid, data, fv): return hmac.new(key, cid.to_bytes(2, "big") + data + fv.to_bytes(4, "big"), hashlib.sha256).digest()[:4]
class Receiver:
    def __init__(s): s.last = 0
    def rx(s, cid, data, fv, mac):
        if fv <= s.last: return "거부(신선도: 이미 쓴 카운터)"
        if not hmac.compare_digest(mac, tag(KEY, cid, data, fv)): return "거부(MAC 불일치)"
        s.last = fv; return "수락"
r = Receiver()
speed = (6000).to_bytes(2, "big")
print("정상 ECU, 카운터 1:", r.rx(0x1A0, speed, 1, tag(KEY, 0x1A0, speed, 1)))
print("정상 ECU, 카운터 2:", r.rx(0x1A0, speed, 2, tag(KEY, 0x1A0, speed, 2)))
fake = (0).to_bytes(2, "big")
print("공격자, 키 없이 임의 MAC:", r.rx(0x1A0, fake, 3, os.urandom(4)))
print("공격자, 기록한 카운터 2 프레임 재전송:", r.rx(0x1A0, speed, 2, tag(KEY, 0x1A0, speed, 2)))
tries = 0
while True:
    tries += 1
    if hmac.compare_digest(os.urandom(4)[:1] + b"", tag(KEY, 0x1A0, fake, 3)[:1]): break
print(f"참고: 1바이트 MAC이면 평균 256번에 한 번 맞는다(이번 실행 {tries}번째에 맞음). 4바이트면 약 43억 번에 한 번이다.")
