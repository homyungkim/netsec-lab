"""실습 12 방어(학생 작성): GOOSE HMAC 태그를 손으로 검증한다.
   python3 verify_tag.py --selftest
"""
import sys, hmac, hashlib
sys.path.insert(0, "/lab/labs/ch12")
from gooselib import build_frame, parse_frame, TAG_LEN

def tag_ok(pdu, tag, key):
    # TODO: key로 pdu의 HMAC-SHA256 앞 16바이트(TAG_LEN)를 계산해 tag와 같은지 돌려준다.
    #       힌트: hmac.new(key, pdu, hashlib.sha256).digest()[:TAG_LEN]
    #             비교는 hmac.compare_digest 를 쓴다(타이밍 공격 방지).
    expect = b""   # <- 고쳐라
    return hmac.compare_digest(tag, expect)

if "--selftest" in sys.argv:
    key = b"demo-key-123"
    fr = build_frame(b"\x02\x00\x00\x00\x00\x01", 7, 0, True, key)
    d = parse_frame(fr)
    good = tag_ok(d["pdu"], d["tag"], key)
    bad  = tag_ok(d["pdu"], d["tag"], b"wrong-key")
    forged = parse_frame(build_frame(b"\x02\x00\x00\x00\x00\x99", 9, 0, True))  # 태그 없음
    none = tag_ok(forged["pdu"], forged["tag"], key) if forged["tag"] else False
    print("정상 키:", good, "/ 틀린 키:", bad, "/ 키 없는 위조:", none)
    sys.exit(0 if (good and not bad and not none) else 1)
