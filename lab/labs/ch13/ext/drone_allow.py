#!/usr/bin/env python3
"""과제 13-2 풀이: drone.py에 --allow-unsigned를 더한 모의 드론.
 MAVLink v2로 HEARTBEAT를 보내고, 시동(ARM) 명령을 받으면 시동 상태를 바꾼다.
  python3 drone.py            # 서명 없음 (누구의 명령이든 받는다)
  python3 drone.py --signed   # 서명 필수 (서명 없거나 틀린 명령은 버린다)
  python3 drone_allow.py --signed --allow-unsigned   # 서명을 켜고도 서명 없는 명령을 받는다
ArduPilot SITL 대신 쓰는 가벼운 시뮬레이터다. SITL 구성은 labs/ch13/sitl/ 에 있다.
"""
import argparse, time, sys
sys.path.insert(0, "/lab/labs/ch13")
from mav_common import mavutil, enable_signing

p = argparse.ArgumentParser(); p.add_argument("--signed", action="store_true"); p.add_argument("--allow-unsigned", action="store_true"); a = p.parse_args()
conn = mavutil.mavlink_connection("udpin:0.0.0.0:14550", source_system=1, source_component=1)
if a.signed:
    enable_signing(conn, link_id=1, allow_unsigned=a.allow_unsigned)
mode = "없음" if not a.signed else ("허용(서명 없어도 받음)" if a.allow_unsigned else "필수")
print(f"[drone] 대기 중 (서명 {mode})", flush=True)
armed, last_hb = False, 0
while True:
    m = conn.recv_match(blocking=True, timeout=0.5)
    if time.time() - last_hb > 1:          # 지상국 주소를 알게 된 뒤부터 1초마다 HEARTBEAT
        conn.mav.heartbeat_send(mavutil.mavlink.MAV_TYPE_QUADROTOR, mavutil.mavlink.MAV_AUTOPILOT_GENERIC,
                                mavutil.mavlink.MAV_MODE_FLAG_SAFETY_ARMED if armed else 0, 0, 0)
        last_hb = time.time()
    if m is None or m.get_type() == "BAD_DATA":
        continue
    if m.get_type() == "COMMAND_LONG" and m.command == mavutil.mavlink.MAV_CMD_COMPONENT_ARM_DISARM:
        armed = m.param1 == 1
        sig = "서명됨" if getattr(m, "_signed", False) else "서명 없음"
        print(f"[drone] 시동 명령 수락: armed={armed} (보낸 쪽 {m.get_srcSystem()}, {sig})", flush=True)
        conn.mav.command_ack_send(m.command, mavutil.mavlink.MAV_RESULT_ACCEPTED)
