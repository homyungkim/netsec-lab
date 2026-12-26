#!/usr/bin/env python3
"""과제 6-2 풀이: 단말 쪽 검사에 SQN 비교를 더해 MAC 실패와 동기화 실패를 구별한다.
aka.py의 계산 함수를 그대로 가져다 쓴다. 사용: python3 aka_sqn.py"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from aka import milenage, xor

K = bytes.fromhex("465B5CE8B199B49FAA5F0A2EE238A6BC"); OPC = bytes.fromhex("E8ED289DEBA952E4283B54E88E6183CA")
AMF = bytes.fromhex("8000"); RAND = bytes.fromhex("23553cbe9637a89d218ae64dae47bf35")
SQN_MS = 0x20                                       # 단말이 기억하는 마지막 SQN

def make_autn(sqn):                                 # 네트워크가 인증 벡터를 만든다
    b = sqn.to_bytes(6, "big"); m = milenage(K, OPC, RAND, b, AMF)
    return xor(b, m["ak"]) + AMF + m["mac"]

def ue_check(autn, label):
    ak = milenage(K, OPC, RAND, bytes(6), AMF)["ak"]
    sqn_u = xor(autn[:6], ak)                       # AUTN 앞 6바이트 XOR AK = SQN
    m = milenage(K, OPC, RAND, sqn_u, AMF)
    if m["mac"] != autn[8:]:                        # 1) MAC을 먼저 본다
        print(f"{label} -> MAC 실패 (MAC failure)"); return
    if int.from_bytes(sqn_u, "big") <= SQN_MS:      # 2) MAC은 맞지만 SQN이 오래되었다
        ms = SQN_MS.to_bytes(6, "big")
        s = milenage(K, OPC, RAND, ms, bytes(2))    # AUTS는 SQN_MS와 AMF 0000으로 계산한다(TS 33.102 6.3.3)
        auts = xor(ms, s["ak_s"]) + s["mac_s"]
        print(f"{label} -> 동기화 실패 (AUTS={auts.hex()})"); return
    print(f"{label} -> 정상 (SQN {sqn_u.hex()} 받아들임)")

print(f"단말이 기억하는 SQN_MS = {SQN_MS:012x}")
good = make_autn(0x21)
ue_check(good, "정상 벡터(SQN 0x21)")
ue_check(good[:8] + bytes([good[8] ^ 1]) + good[9:], "MAC 변조 벡터")
ue_check(make_autn(0x1a), "재생 벡터(SQN 0x1a)")
