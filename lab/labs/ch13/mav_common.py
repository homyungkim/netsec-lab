"""실습 13 MAVLink 공용 함수. 서명 키는 실습용 고정 값이다(실제 운용에서는 기체마다 따로 만든다)."""
import hashlib, os
os.environ.setdefault("MAVLINK20", "1")          # MAVLink v2 를 쓴다(서명은 v2에만 있다)
from pymavlink import mavutil

LAB_KEY = hashlib.sha256(b"netsec-lab-2027-uav-signing").digest()   # 32바이트 비밀 키

def enable_signing(conn, link_id, allow_unsigned=False):
    conn.setup_signing(LAB_KEY, sign_outgoing=True, link_id=link_id,
                       allow_unsigned_callback=(lambda m, mid: True) if allow_unsigned else (lambda m, mid: False))
