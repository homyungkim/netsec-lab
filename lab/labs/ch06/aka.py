#!/usr/bin/env python3
"""실습 6: 5G-AKA 인증 벡터를 손으로 계산한다 (MILENAGE, TS 35.206 / TS 33.501 부록 A).
사용: python3 aka.py [--selftest] [--rand 16바이트hex] [--sqn 6바이트hex]"""
import sys, hmac, hashlib, os
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
def E(k, x): e = Cipher(algorithms.AES(k), modes.ECB()).encryptor(); return e.update(x) + e.finalize()
def xor(a, b): return bytes(i ^ j for i, j in zip(a, b))
def rot(x, r): r //= 8; return x[r:] + x[:r]
C = [bytes(15) + bytes([i]) for i in (0, 1, 2, 4, 8)]
R = [64, 0, 32, 64, 96]
def opc(k, op): return xor(E(k, op), op)
def milenage(k, oc, rand, sqn, amf):
    t = E(k, xor(rand, oc))
    in1 = sqn + amf + sqn + amf
    out1 = xor(E(k, xor(rot(xor(in1, oc), R[0]), xor(t, C[0]))), oc)
    o = [xor(E(k, xor(rot(xor(t, oc), R[i]), C[i])), oc) for i in range(1, 5)]
    return dict(mac=out1[:8], mac_s=out1[8:], res=o[0][8:], ak=o[0][:6], ck=o[1], ik=o[2], ak_s=o[3][:6])
def kdf(key, fc, *ps):          # TS 33.220 부록 B.2 KDF
    s = bytes([fc]) + b"".join(p + len(p).to_bytes(2, "big") for p in ps)
    return hmac.new(key, s, hashlib.sha256).digest()
def selftest():                 # TS 35.208 시험 세트 1
    k = bytes.fromhex("465b5ce8b199b49faa5f0a2ee238a6bc"); oc = opc(k, bytes.fromhex("cdc202d5123e20f62b6d676ac72cb318"))
    m = milenage(k, oc, bytes.fromhex("23553cbe9637a89d218ae64dae47bf35"), bytes.fromhex("ff9bb4d0b607"), bytes.fromhex("b9b9"))
    want = dict(mac="4a9ffac354dfafb3", res="a54211d5e3ba50bf", ck="b40ba9a3c58b2a05bbf0d987b21bf8cb", ik="f769bcd751044604127672711c6d3441", ak="aa689c648370")
    ok = oc.hex() == "cd63cb71954a9f4e48a5994e37a02baf" and all(m[x].hex() == v for x, v in want.items())
    print("TS 35.208 시험 세트 1:", "일치" if ok else "불일치"); return ok
if __name__ == "__main__":
    a = sys.argv[1:]
    if "--selftest" in a: sys.exit(0 if selftest() else 1)
    K = bytes.fromhex("465B5CE8B199B49FAA5F0A2EE238A6BC"); OPC = bytes.fromhex("E8ED289DEBA952E4283B54E88E6183CA")
    AMF = bytes.fromhex("8000"); SNN = b"5G:mnc070.mcc999.3gppnetwork.org"
    rand = bytes.fromhex(a[a.index("--rand")+1]) if "--rand" in a else os.urandom(16)
    sqn = bytes.fromhex(a[a.index("--sqn")+1]) if "--sqn" in a else bytes.fromhex("000000000021")
    m = milenage(K, OPC, rand, sqn, AMF)
    autn = xor(sqn, m["ak"]) + AMF + m["mac"]
    kausf = kdf(m["ck"] + m["ik"], 0x6A, SNN, xor(sqn, m["ak"]))
    xres_s = kdf(m["ck"] + m["ik"], 0x6B, SNN, rand, m["res"])[16:]
    hxres_s = hashlib.sha256(rand + xres_s).digest()[16:]
    kseaf = kdf(kausf, 0x6C, SNN)
    print("[UDM이 만들어 AUSF로]  RAND  ", rand.hex()); print("                      AUTN  ", autn.hex())
    print("                      XRES* ", xres_s.hex()); print("                      KAUSF ", kausf.hex())
    print("[AUSF가 AMF로]        HXRES*", hxres_s.hex()); print("[단말로 가는 것]      RAND, AUTN 두 값뿐")
    print("[인증 성공 뒤 AMF로]   KSEAF ", kseaf.hex())
    # 단말 쪽: 같은 K로 AUTN을 검증하고 RES*를 만든다
    ak = milenage(K, OPC, rand, bytes(6), AMF)["ak"]; sqn_u = xor(autn[:6], ak)
    mu = milenage(K, OPC, rand, sqn_u, AMF)
    print("[단말]  AUTN의 MAC 검증", "통과" if mu["mac"] == autn[8:] else "실패", "/ SQN", sqn_u.hex())
    res_s = kdf(mu["ck"] + mu["ik"], 0x6B, SNN, rand, mu["res"])[16:]
    print("[단말]  RES*  ", res_s.hex(), "→ AMF는 SHA-256(RAND‖RES*)를 HXRES*와 비교:",
          "일치" if hashlib.sha256(rand + res_s).digest()[16:] == hxres_s else "불일치")
    bad = autn[:8] + bytes([autn[8] ^ 1]) + autn[9:]
    print("[가짜 기지국] MAC 1비트 바꾼 AUTN →", "통과" if mu["mac"] == bad[8:] else "단말이 거부 (MAC failure)")
