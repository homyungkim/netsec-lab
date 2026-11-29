#!/usr/bin/env python3
"""실습 6: SUCI 보호 방식 A(X25519 ECIES, TS 33.501 부록 C.3) 계산과 복호.
사용: python3 suci.py [IMSI] [--eph 임시개인키hex]"""
import sys, hashlib, hmac
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives import serialization as S
HN_PRIV = bytes.fromhex("c53c22208b61860b06c62e5406a7b330c2b577aa5558981510d128247d38bd1d")  # 3GPP 시험용 홈망 개인키
RAW = dict(encoding=S.Encoding.Raw, format=S.PublicFormat.Raw)
def kdf(z, info, n):            # ANSI X9.63 KDF, SHA-256
    out, c = b"", 1
    while len(out) < n:
        out += hashlib.sha256(z + c.to_bytes(4, "big") + info).digest(); c += 1
    return out[:n]
def bcd(d):                     # MSIN 숫자를 니블 순서를 바꾼 BCD로 (홀수면 F 채움)
    d = d + "F" * (len(d) % 2)
    return bytes(int(d[i+1] + d[i], 16) for i in range(0, len(d), 2))
def ctr(key, icb, data):
    e = Cipher(algorithms.AES(key), modes.CTR(icb)).encryptor(); return e.update(data) + e.finalize()
def conceal(msin, eph_priv, hn_pub):
    eph = X25519PrivateKey.from_private_bytes(eph_priv); epub = eph.public_key().public_bytes(**RAW)
    z = eph.exchange(X25519PublicKey.from_public_bytes(hn_pub))
    k = kdf(z, epub, 64); ek, icb, mk = k[:16], k[16:32], k[32:]
    ct = ctr(ek, icb, bcd(msin)); tag = hmac.new(mk, ct, hashlib.sha256).digest()[:8]
    return epub, ct, tag, z
def reveal(epub, ct, tag):
    hn = X25519PrivateKey.from_private_bytes(HN_PRIV)
    z = hn.exchange(X25519PublicKey.from_public_bytes(epub))
    k = kdf(z, epub, 64); ek, icb, mk = k[:16], k[16:32], k[32:]
    if not hmac.compare_digest(hmac.new(mk, ct, hashlib.sha256).digest()[:8], tag): return None
    p = ctr(ek, icb, ct).hex(); return "".join(p[i+1] + p[i] for i in range(0, len(p), 2)).rstrip("f")
def selftest():                 # TS 33.501 부록 C.4.3 보호 방식 A 시험 값
    eph = bytes.fromhex("c80949f13ebe61af4ebdbd293ea4f942696b9e815d7e8f0096bbf6ed7de62256")
    hn_pub = X25519PrivateKey.from_private_bytes(HN_PRIV).public_key().public_bytes(**RAW)
    e = X25519PrivateKey.from_private_bytes(eph); epub = e.public_key().public_bytes(**RAW)
    k = kdf(e.exchange(X25519PublicKey.from_public_bytes(hn_pub)), epub, 64)
    ct = ctr(k[:16], k[16:32], bytes.fromhex("00012080f6")); tag = hmac.new(k[32:], ct, hashlib.sha256).digest()[:8]
    ok = (epub.hex().startswith("b2e92f83") and ct.hex() == "cb02352410" and tag.hex() == "cddd9e730ef3fa87")
    print("TS 33.501 C.4.3 시험 값:", "일치" if ok else "불일치"); return ok
if __name__ == "__main__":
    a = sys.argv[1:]
    if "--selftest" in a: sys.exit(0 if selftest() else 1)
    imsi = a[0] if a and not a[0].startswith("--") else "999700000000001"
    eph = bytes.fromhex(a[a.index("--eph")+1]) if "--eph" in a else X25519PrivateKey.generate().private_bytes(S.Encoding.Raw, S.PrivateFormat.Raw, S.NoEncryption())
    mcc, mnc, msin = imsi[:3], imsi[3:5], imsi[5:]   # 이 실습의 PLMN은 999-70(MNC 두 자리)
    hn_pub = X25519PrivateKey.from_private_bytes(HN_PRIV).public_key().public_bytes(**RAW)
    epub, ct, tag, z = conceal(msin, eph, hn_pub)
    print("SUPI            imsi-" + imsi)
    print("홈망 공개키     " + hn_pub.hex())
    print("단말 임시 공개키 " + epub.hex())
    print("공유 비밀       " + z.hex())
    print("암호화된 MSIN   " + ct.hex())
    print("MAC 태그        " + tag.hex())
    print(f"SUCI            suci-0-{mcc}-{mnc}-0000-1-1-{epub.hex()}{ct.hex()}{tag.hex()}")
    print("홈망 복호 결과  " + str(reveal(epub, ct, tag)))
    bad = bytes([ct[0] ^ 1]) + ct[1:] if ct else ct
    print("1비트 바꾼 SUCI " + str(reveal(epub, bad, tag)))
