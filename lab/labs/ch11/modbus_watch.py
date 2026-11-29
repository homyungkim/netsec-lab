#!/usr/bin/env python3
"""실습 11 3부: 캡처 파일의 Modbus/TCP 요청을 허용 목록과 대조한다.
허용 목록 한 줄 = (보낸 주소, 기능 코드, 첫 레지스터, 마지막 레지스터). 평상시 HMI는 0~1번을 읽기만 한다.
목록에 없는 요청은 기능 코드별로 묶어 경보를 낸다. 사용: python3 modbus_watch.py modbus.pcap"""
import sys, struct, collections
from scapy.all import rdpcap, IP, TCP
ALLOW = [("10.20.30.40", 3, 0, 1)]
NAME = {3: "레지스터 읽기", 6: "레지스터 하나 쓰기", 16: "여러 레지스터 쓰기", 43: "장치 식별", 8: "진단"}
seen, bad = collections.Counter(), collections.Counter()
for p in rdpcap(sys.argv[1]):
    if IP not in p or TCP not in p or p[TCP].dport != 502: continue
    d = bytes(p[TCP].payload)
    while len(d) >= 8:                                    # 한 세그먼트에 요청이 여럿 붙어 올 수 있다
        ln = struct.unpack(">H", d[4:6])[0]; pdu = d[7:6 + ln]; d = d[6 + ln:]
        fc = pdu[0]; addr = struct.unpack(">H", pdu[1:3])[0] if len(pdu) >= 3 and fc in (3, 6, 16) else None
        cnt = 1 if fc == 6 else (struct.unpack(">H", pdu[3:5])[0] if fc in (3, 16) else 0)
        ok = any(p[IP].src == s and fc == f and addr is not None and lo <= addr and addr + cnt - 1 <= hi for s, f, lo, hi in ALLOW)
        key = (p[IP].src, fc, addr, cnt)
        (seen if ok else bad)[key] += 1
print(f"허용 목록에 맞는 요청 {sum(seen.values())}건")
for (src, fc, addr, cnt), n in sorted(bad.items(), key=lambda x: (x[0][1], x[0][2] or 0)):
    where = f" 레지스터 {addr}" + (f"~{addr + cnt - 1}" if cnt > 1 else "") if addr is not None else ""
    print(f"경보: {src} 기능 코드 {fc}({NAME.get(fc, '?')}){where} {n}건")
