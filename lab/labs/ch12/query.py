"""실습 12: PACS에 환자 검사 목록을 묻는다(C-FIND).

사용: python3 query.py --aet CT01 [--host 10.81.0.20] [--port 11112]
"""
import argparse, logging
from pydicom.dataset import Dataset
from pynetdicom import AE
from pynetdicom.sop_class import StudyRootQueryRetrieveInformationModelFind

ap = argparse.ArgumentParser()
ap.add_argument("--aet", default="ANYONE")
ap.add_argument("--host", default="10.81.0.20")
ap.add_argument("--port", type=int, default=11112)
a = ap.parse_args()
logging.getLogger("pynetdicom").setLevel(logging.CRITICAL)
ae = AE(ae_title=a.aet)
ae.add_requested_context(StudyRootQueryRetrieveInformationModelFind)
q = Dataset(); q.QueryRetrieveLevel = "STUDY"; q.PatientName = "*"; q.PatientID = ""; q.StudyDate = ""
assoc = ae.associate(a.host, a.port, ae_title="PACS")
if not assoc.is_established:
    print(f"[{a.aet}] PACS 연결 실패: 서버가 연결을 끊었다"); raise SystemExit(1)
rows = []
for status, ds in assoc.send_c_find(q, StudyRootQueryRetrieveInformationModelFind):
    if status and status.Status in (0xFF00, 0xFF01) and ds is not None:
        rows.append(f"{ds.PatientID} {ds.PatientName} {ds.StudyDate}")
if assoc.is_established:
    assoc.release()
if not rows:
    print(f"[{a.aet}] 받은 검사 0건: 연결이 중간에 끊겼다"); raise SystemExit(1)
for r in rows: print("  " + r)
print(f"[{a.aet}] 받은 검사 {len(rows)}건")
