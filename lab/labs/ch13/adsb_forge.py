#!/usr/bin/env python3
"""실습 13-2: ADS-B에 인증이 없다는 것을 파일 위에서 확인한다(송신 없음, pyModeS 3.x).
  1) 기록된 식별 메시지에서 비트 하나를 바꾸면 CRC가 깨진다.
  2) 그러나 편명을 바꾼 뒤 CRC를 다시 계산하면 수신기는 진짜와 구분하지 못한다.
결과는 표준 출력과 /captures/ch13/adsb-forged.txt 에 쓴다. 이 파일을 adsb_decode.py 에 넣어 본다.
"""
import os
import pyModeS as pms
from pyModeS.util import crc

CHARS = "#ABCDEFGHIJKLMNOPQRSTUVWXYZ#####_###############0123456789######"
orig = "8D4840D6202CC371C32CE0576098"

def with_callsign(msg, cs):
    bits = bin(int(msg, 16))[2:].zfill(112)
    cs = cs.ljust(8, "_")[:8]
    cbits = "".join(bin(CHARS.index(c))[2:].zfill(6) for c in cs)
    body = bits[:40] + cbits                       # 헤더·ICAO·TC·CA(40비트) + 편명(48비트)
    zero = hex(int(body + "0" * 24, 2))[2:].upper().zfill(28)
    parity = crc(zero)                             # 패리티를 0으로 두고 구한 나머지가 곧 패리티다
    return hex(int(body + bin(parity)[2:].zfill(24), 2))[2:].upper().zfill(28)

flipped = hex(int(orig, 16) ^ (1 << 30))[2:].upper().zfill(28)
forged = with_callsign(orig, "GHOST01")

os.makedirs("/captures/ch13", exist_ok=True)
with open("/captures/ch13/adsb-forged.txt", "w") as f:
    f.write(f"1457996403.5 {orig}\n1457996404.0 {flipped}\n1457996405.0 {forged}\n")
for name, m in [("원본", orig), ("비트변조", flipped), ("위조", forged)]:
    d = pms.decode(m)
    print(f"{name:5} {m} CRC유효={d.get('crc_valid')} 편명={d.get('callsign')}")
