"""실습 12 공통: GOOSE 프레임을 만들고 읽는다 (표준 라이브러리만 사용).

IEC 61850-8-1의 GOOSE 프레임 구조를 따르되, 실습에 필요한 칸만 쓴다.
  목적지 MAC 01:0c:cd:01:00:01 | EtherType 0x88B8 | APPID | 길이 | 예약1 | 예약2 | goosePdu(BER)
인증(--auth)은 IEC 62351-6의 생각을 단순화했다. PDU 뒤에 HMAC-SHA256 앞 16바이트를 붙이고,
예약1 칸에 그 길이(16)를 적는다. 표준의 실제 확장 형식과는 다르다.
"""
import hmac, hashlib, os, socket, struct, subprocess, time

ETH_GOOSE = 0x88B8
DST = bytes.fromhex("010ccd010001")
GOCB = "IED1LD0/LLN0$GO$gcbTrip"
DATSET = "IED1LD0/LLN0$dsTrip"
GOID = "IED1_TRIP"
APPID = 0x0001
TAG_LEN = 16


def iface_for(prefix):
    """주어진 주소 대역(예: 10.80.0.)에 붙은 인터페이스 이름. GOOSE_IFACE로 바꿀 수 있다."""
    if os.environ.get("GOOSE_IFACE"):
        return os.environ["GOOSE_IFACE"]
    out = subprocess.run(["ip", "-o", "-4", "addr"], capture_output=True, text=True).stdout
    for ln in out.splitlines():
        p = ln.split()
        if p[3].startswith(prefix):
            return p[1].split("@")[0]
    raise SystemExit(f"{prefix} 대역의 인터페이스가 없다")


def mac_of(ifc):
    return bytes.fromhex(open(f"/sys/class/net/{ifc}/address").read().strip().replace(":", ""))


def _tlv(tag, val):
    n = len(val)
    ln = bytes([n]) if n < 128 else (bytes([0x81, n]) if n < 256 else bytes([0x82]) + n.to_bytes(2, "big"))
    return bytes([tag]) + ln + val


def _uint(v):
    b = v.to_bytes(max(1, (v.bit_length() + 8) // 8), "big")
    return b


def build_pdu(st, sq, trip, ttl=2000):
    t = time.time()
    ts = int(t).to_bytes(4, "big") + int((t % 1) * 2**24).to_bytes(3, "big") + b"\x0a"
    body = (_tlv(0x80, GOCB.encode()) + _tlv(0x81, _uint(ttl)) + _tlv(0x82, DATSET.encode()) +
            _tlv(0x83, GOID.encode()) + _tlv(0x84, ts) + _tlv(0x85, _uint(st)) + _tlv(0x86, _uint(sq)) +
            _tlv(0x87, b"\x00") + _tlv(0x88, _uint(1)) + _tlv(0x89, b"\x00") + _tlv(0x8A, _uint(1)) +
            _tlv(0xAB, _tlv(0x83, b"\x01" if trip else b"\x00")))
    return _tlv(0x61, body)


def build_frame(src, st, sq, trip, key=None):
    pdu = build_pdu(st, sq, trip)
    ext = b""
    if key:
        ext = hmac.new(key, pdu, hashlib.sha256).digest()[:TAG_LEN]
    length = 8 + len(pdu) + len(ext)
    hdr = struct.pack("!HHHH", APPID, length, len(ext), 0)
    return DST + src + struct.pack("!H", ETH_GOOSE) + hdr + pdu + ext


def _read_tlv(b, i):
    tag = b[i]; n = b[i + 1]; i += 2
    if n & 0x80:
        k = n & 0x7F; n = int.from_bytes(b[i:i + k], "big"); i += k
    return tag, b[i:i + n], i + n


def parse_frame(fr):
    """프레임을 사전으로. GOOSE가 아니면 None."""
    if len(fr) < 22 or struct.unpack("!H", fr[12:14])[0] != ETH_GOOSE:
        return None
    appid, length, r1, r2 = struct.unpack("!HHHH", fr[14:22])
    tag, pdu_body, end = _read_tlv(fr, 22)
    pdu = fr[22:end]
    ext = fr[end:end + r1] if r1 else b""
    d = {"src": fr[6:12].hex(":"), "pdu": pdu, "tag": ext}
    i = 0
    while i < len(pdu_body):
        t, v, i = _read_tlv(pdu_body, i)
        if t == 0x80: d["gocb"] = v.decode()
        elif t == 0x85: d["st"] = int.from_bytes(v, "big")
        elif t == 0x86: d["sq"] = int.from_bytes(v, "big")
        elif t == 0xAB:
            _, bv, _ = _read_tlv(v, 0); d["trip"] = bv != b"\x00"
    return d


def check_tag(d, key):
    if not d["tag"]:
        return False
    return hmac.compare_digest(d["tag"], hmac.new(key, d["pdu"], hashlib.sha256).digest()[:TAG_LEN])


def raw_socket(ifc):
    s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(ETH_GOOSE))
    s.bind((ifc, ETH_GOOSE))
    return s


def env_key():
    k = os.environ.get("GOOSE_KEY")
    return k.encode() if k else None
