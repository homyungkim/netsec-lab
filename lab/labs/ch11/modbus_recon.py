#!/usr/bin/env python3
"""실습 11 3부: Modbus/TCP 정찰. 쓰기 전에 공격자가 먼저 하는 일을 소켓으로 직접 해 본다.
 (1) 기능 코드 43, MEI 14(장치 식별): 제조사·모델·펌웨어 판을 묻는다.
 (2) 기능 코드 3으로 레지스터 0~9를 읽어 값이 있는 칸을 찾는다.
어느 요청에도 인증이 없다. 사용: python3 modbus_recon.py [PLC 주소]"""
import socket, struct, sys
PLC = (sys.argv[1] if len(sys.argv) > 1 else "10.40.0.10", 502)
tid = 0
def ask(pdu):
    global tid
    tid += 1
    s.sendall(struct.pack(">HHHB", tid, 0, len(pdu) + 1, 1) + pdu)
    r = s.recv(512); return r[7:]
s = socket.create_connection(PLC, timeout=4)
r = ask(bytes([0x2B, 0x0E, 0x01, 0x00]))           # 43, MEI 14, 기본 정보, 객체 0부터
if r[0] == 0x2B:
    n, i, names = r[6], 7, {0: "제조사", 1: "모델", 2: "펌웨어 판"}
    for _ in range(n):
        oid, ln = r[i], r[i + 1]; print(f"[recon] 장치 식별 {names.get(oid, oid)}: {r[i+2:i+2+ln].decode()}"); i += 2 + ln
else:
    print("[recon] 장치 식별 거부, 예외 코드", r[1])
r = ask(struct.pack(">BHH", 3, 0, 10))
vals = struct.unpack(f">{r[1] // 2}H", r[2:2 + r[1]])
print("[recon] 레지스터 0~9:", " ".join(f"{i}={v}" for i, v in enumerate(vals)))
print("[recon] 값이 있는 칸:", [i for i, v in enumerate(vals) if v])
s.close()
