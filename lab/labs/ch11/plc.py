#!/usr/bin/env python3
"""실습 11 모의 PLC: 탱크 온도 제어기
  보유 레지스터 0 = 현재 온도(°C x10), 1 = 설정 온도(°C x10), 코일 0 = 히터 켜짐
설정 온도에 맞춰 히터를 켜고 끄며 1초마다 온도를 갱신한다. 설정 온도가 바뀌면 한 줄을 찍고,
탱크 온도가 안전 한계(90°C)를 넘는 순간 경고를 찍는다. 실제 장비를 흉내 낸 교육용 시뮬레이터다.
"""
import asyncio
from pymodbus.server import StartAsyncTcpServer
from pymodbus import ModbusDeviceIdentification
from pymodbus.datastore import ModbusSequentialDataBlock, ModbusDeviceContext, ModbusServerContext

# pymodbus 3.x는 요청 주소에 1을 더해 블록을 찾으므로 블록 시작 주소를 1로 둔다(레지스터 0 = 값 목록의 첫 칸).
hr = ModbusSequentialDataBlock(1, [250, 600] + [0] * 8)    # 25.0°C, 설정 60.0°C
co = ModbusSequentialDataBlock(1, [False] * 8)
dev = ModbusDeviceContext(hr=hr, co=co)
ctx = ModbusServerContext(devices=dev, single=True)

# 기능 코드 43(장치 식별)에 답할 정보. 실제 PLC도 제조사·모델·펌웨어 판을 이렇게 내준다.
ident = ModbusDeviceIdentification(info_name={"VendorName": "LabCtl", "ProductCode": "TC-100", "MajorMinorRevision": "2.4.1"})

LIMIT = 900                                       # 안전 한계 90.0°C

async def process():
    last_setp, hot = None, False
    while True:
        temp, setp = hr.getValues(1, 2)            # 레지스터 0·1
        if last_setp is not None and setp != last_setp:
            note = ", 안전 한계 초과" if setp > LIMIT else ""
            print(f"[plc] 설정 온도 변경 {last_setp/10:.1f}°C -> {setp/10:.1f}°C{note}", flush=True)
        last_setp = setp
        heater = temp < setp
        temp = max(temp + (15 if heater else -5), 150)
        hr.setValues(1, [temp])
        co.setValues(1, [heater])
        if temp > LIMIT and not hot:
            print(f"[plc] 경고: 탱크 온도 {temp/10:.1f}°C, 안전 한계 초과", flush=True)
        hot = temp > LIMIT
        await asyncio.sleep(1)

async def main():
    asyncio.create_task(process())
    print("[plc] Modbus/TCP 502 대기", flush=True)
    await StartAsyncTcpServer(context=ctx, identity=ident, address=("0.0.0.0", 502))

asyncio.run(main())
