"""실습 12 3부: BACnet/IP 패킷을 표준 라이브러리만으로 만들고 읽는 최소 구현.
교육용으로 이 실습에 필요한 것만 다룬다: Who-Is, I-Am, ReadProperty, WriteProperty, SimpleACK, ComplexACK, Error.
패킷은 세 겹이다.
  BVLC(4바이트): 0x81(BACnet/IP), 기능(0x0A 유니캐스트, 0x0B 브로드캐스트), 전체 길이 2바이트
  NPDU(2바이트): 버전 0x01, 제어(0x04 = 응답을 기대함, 0x00 = 기대하지 않음)
  APDU: 첫 바이트 상위 4비트가 종류(0 확인 요청, 1 비확인 요청, 2 SimpleACK, 3 ComplexACK, 5 Error)
"""
import struct

PORT = 47808
OBJ_DEVICE, OBJ_AV = 8, 2                        # 객체 종류: 장치, 아날로그 값
PROP = {"present-value": 85, "priority-array": 87, "relinquish-default": 104, "object-name": 77}
SVC_WHOIS, SVC_IAM, SVC_READ, SVC_WRITE = 8, 0, 12, 15

def bvlc(npdu_apdu, broadcast=False):
    return struct.pack(">BBH", 0x81, 0x0B if broadcast else 0x0A, 4 + len(npdu_apdu)) + npdu_apdu

def npdu(expect_reply):
    return bytes([0x01, 0x04 if expect_reply else 0x00])

def objid(otype, inst):
    return struct.pack(">I", (otype << 22) | inst)

# --- 태그 붙이기: [태그 번호 4비트][문맥 여부 1비트][길이 3비트] ---
def ctx(tag, data):
    return bytes([(tag << 4) | 0x08 | len(data)]) + data

def app_real(v):
    return b"\x44" + struct.pack(">f", v)         # 응용 태그 4(실수), 길이 4

def app_null():
    return b"\x00"                                # 응용 태그 0(NULL), 길이 0

def whois():
    return bvlc(npdu(False) + bytes([0x10, SVC_WHOIS]), broadcast=True)

def iam(dev_inst, vendor=999):
    body = b"\xc4" + objid(OBJ_DEVICE, dev_inst) + b"\x22\x05\xc4" + b"\x91\x00" + b"\x21" + bytes([vendor & 0xFF])
    return bvlc(npdu(False) + bytes([0x10, SVC_IAM]) + body, broadcast=True)

def read_req(invoke, inst, prop):
    apdu = bytes([0x00, 0x05, invoke, SVC_READ]) + ctx(0, objid(OBJ_AV, inst)) + ctx(1, bytes([PROP[prop]]))
    return bvlc(npdu(True) + apdu)

def write_req(invoke, inst, value, priority=None):
    v = app_null() if value is None else app_real(value)
    apdu = bytes([0x00, 0x05, invoke, SVC_WRITE]) + ctx(0, objid(OBJ_AV, inst)) + ctx(1, bytes([PROP["present-value"]]))
    apdu += b"\x3e" + v + b"\x3f"                 # 문맥 태그 3을 열고(3E) 값을 넣고 닫는다(3F)
    if priority is not None:
        apdu += ctx(4, bytes([priority]))
    return bvlc(npdu(True) + apdu)

def simple_ack(invoke, svc):
    return bvlc(npdu(False) + bytes([0x20, invoke, svc]))

def complex_ack(invoke, svc, inst, prop, values):
    body = ctx(0, objid(OBJ_AV, inst)) + ctx(1, bytes([PROP[prop]])) + b"\x3e" + b"".join(values) + b"\x3f"
    return bvlc(npdu(False) + bytes([0x30, invoke, svc]) + body)

def error(invoke, svc, eclass=2, ecode=40):      # 2 = property 오류, 40 = write-access-denied
    return bvlc(npdu(False) + bytes([0x50, invoke, svc, 0x91, eclass, 0x91, ecode]))

def parse(pkt):
    """받은 패킷을 사전으로 푼다. 이 실습이 쓰는 모양만 안다."""
    if len(pkt) < 6 or pkt[0] != 0x81:
        return None
    n = 4 + 2                                     # BVLC 4 + NPDU 2 (이 실습은 경로 정보 없는 NPDU만 쓴다)
    a = pkt[n:]
    kind = a[0] >> 4
    r = {"bvlc_func": pkt[1], "kind": kind}
    if kind == 1:                                 # 비확인 요청
        r["service"] = a[1]
        if a[1] == SVC_IAM:
            r["device"] = struct.unpack(">I", a[3:7])[0] & 0x3FFFFF
        return r
    if kind == 0:                                 # 확인 요청
        r["invoke"], r["service"] = a[2], a[3]
        p = a[4:]
        r["inst"] = struct.unpack(">I", p[1:5])[0] & 0x3FFFFF
        r["prop"] = p[6]
        p = p[7:]
        if r["service"] == SVC_WRITE:
            assert p[0] == 0x3E
            if p[1] == 0x00:
                r["value"], p = None, p[3:]
            else:
                r["value"], p = struct.unpack(">f", p[2:6])[0], p[7:]
            r["priority"] = p[1] if p and (p[0] >> 4) == 4 else 16   # 우선순위가 없으면 16
        return r
    if kind in (2, 3, 5):
        r["invoke"], r["service"] = a[1], a[2]
        if kind == 3:
            vals, p = [], a[3:]
            i = p.index(0x3E) + 1
            while p[i] != 0x3F:
                if p[i] == 0x00:
                    vals.append(None); i += 1
                else:
                    vals.append(round(struct.unpack(">f", p[i + 1:i + 5])[0], 2)); i += 5
            r["values"] = vals
        return r
    return r
