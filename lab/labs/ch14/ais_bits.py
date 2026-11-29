#!/usr/bin/env python3
"""실습 14 3부: !AIVDM 문장의 페이로드를 라이브러리 없이 비트 단위로 푼다(메시지 1·2·3형 위치 보고).
  python3 ais_bits.py '!AIVDM,1,1,,A,....,0*hh'
페이로드 한 글자는 6비트다. 글자 코드에서 48을 빼고, 40보다 크면 8을 더 뺀다.
결과를 pyais의 해석과 나란히 찍어 같은지 확인한다."""
import sys
from functools import reduce
from pyais import decode

line = sys.argv[1].strip()
body, cs = line[1:].split("*")
calc = reduce(lambda x, c: x ^ ord(c), body, 0)                  # $(!)와 * 사이 글자를 모두 XOR
f = body.split(",")
print(f"문장: 조각 {f[1]}개 중 {f[2]}번, 채널 {f[4]}, 채움 비트 {f[6]}, 체크섬 {cs} (계산 {calc:02X})")
bits = ""
for ch in f[5]:
    v = ord(ch) - 48
    if v > 40: v -= 8
    bits += format(v, "06b")
def u(a, n): return int(bits[a:a + n], 2)
def s(a, n):
    v = u(a, n); return v - (1 << n) if v >> (n - 1) else v
mt = u(0, 6)
print(f"비트 {len(bits)}개, 메시지 {mt}형")
if mt in (1, 2, 3):
    mine = {"mmsi": u(8, 30), "status": u(38, 4), "speed": u(50, 10) / 10,
            "lon": round(s(61, 28) / 600000, 5), "lat": round(s(89, 27) / 600000, 5), "course": u(116, 12) / 10}
    print("  0-5   메시지 종류", mt)
    print("  8-37  MMSI      ", mine["mmsi"])
    print("  50-59 속력      ", mine["speed"], "노트 (0.1노트 단위)")
    print("  61-88 경도      ", mine["lon"], "(1/10000분 단위, 부호 있음)")
    print("  89-115 위도     ", mine["lat"])
    print("  116-127 침로    ", mine["course"], "도 (0.1도 단위)")
    lib = decode(line)
    same = all(abs(float(getattr(lib, k)) - v) < 1e-4 for k, v in mine.items())
    print("pyais와 비교:", "모두 같음" if same else f"다름 {lib}")
