#!/usr/bin/env python3
"""실습 11 모의 HMI: 1초마다 PLC의 온도·설정값을 읽기만 한다(기능 코드 3)."""
import time
from pymodbus.client import ModbusTcpClient

c = ModbusTcpClient("10.40.0.10", port=502, timeout=2)
while True:
    try:
        if not c.connected:
            c.connect()
        r = c.read_holding_registers(0, count=2, device_id=1)
        if not r.isError():
            print(f"[hmi] 온도 {r.registers[0]/10:.1f}°C / 설정 {r.registers[1]/10:.1f}°C", flush=True)
    except Exception as e:
        print("[hmi] 연결 실패:", e, flush=True)
        c.close()
    time.sleep(1)
