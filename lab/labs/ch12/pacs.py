"""실습 12 pacs: 영상 저장 서버(PACS)의 조회(C-FIND) 기능만 흉내 낸다. 환자 정보는 모두 가짜다.

사용: python3 pacs.py [--secs 30] [--check] [--port 11112]
--check: 허용 목록에 있는 (호출 AE 이름, IP 주소) 쌍만 받는다. 기본 허용: CT01 = 10.81.0.30
"""
import argparse, logging, threading, time
from pydicom.dataset import Dataset
from pynetdicom import AE, evt
from pynetdicom.sop_class import StudyRootQueryRetrieveInformationModelFind, Verification

ap = argparse.ArgumentParser()
ap.add_argument("--secs", type=int, default=30)
ap.add_argument("--check", action="store_true")
ap.add_argument("--port", type=int, default=11112)
ap.add_argument("--allow", default="CT01=10.81.0.30")
a = ap.parse_args()
logging.getLogger("pynetdicom").setLevel(logging.CRITICAL)
ALLOW = dict(x.split("=") for x in a.allow.split(","))

STUDIES = []
for i in range(1, 6):
    d = Dataset()
    d.PatientName = f"VIRTUAL^PATIENT{i:02d}"; d.PatientID = f"V{1000+i}"
    d.StudyDate = f"202611{20+i:02d}"; d.ModalitiesInStudy = "CT"
    d.StudyInstanceUID = f"1.2.826.0.1.3680043.10.1234.{i}"; d.QueryRetrieveLevel = "STUDY"
    STUDIES.append(d)
stats = {"ok": 0, "deny": 0}


def on_open(event):
    """연결 요청(A-ASSOCIATE-RQ)이 오면 호출 AE 이름과 출발지 주소를 함께 본다."""
    p = event.primitive
    if not a.check or type(p).__name__ != "A_ASSOCIATE" or p.result is not None:
        return
    who = event.assoc.requestor
    aet = p.calling_ae_title
    aet = (aet.decode() if isinstance(aet, bytes) else aet).strip()
    if ALLOW.get(aet) != who.address:
        why = "모르는 AE 이름" if aet not in ALLOW else "AE 이름과 주소가 맞지 않음"
        print(f"[pacs] 거부: {who.address} (호출 AE {aet}) — {why}", flush=True)
        stats["deny"] += 1
        event.assoc.abort()


def on_find(event):
    who = event.assoc.requestor
    aet = who.ae_title.strip() if isinstance(who.ae_title, str) else who.ae_title.decode().strip()
    print(f"[pacs] 조회 응답: {who.address} (호출 AE {aet})에 검사 {len(STUDIES)}건", flush=True)
    stats["ok"] += 1
    for d in STUDIES:
        yield 0xFF00, d


ae = AE(ae_title="PACS")
ae.add_supported_context(StudyRootQueryRetrieveInformationModelFind)
ae.add_supported_context(Verification)
srv = ae.start_server(("0.0.0.0", a.port), block=False,
                      evt_handlers=[(evt.EVT_ACSE_RECV, on_open), (evt.EVT_C_FIND, on_find)])
print(f"[pacs] TCP {a.port}번에서 대기 (검사 {'켬' if a.check else '없음'})", flush=True)
time.sleep(a.secs)
srv.shutdown()
print(f"[pacs] 응답 {stats['ok']}건, 거부 {stats['deny']}건", flush=True)
