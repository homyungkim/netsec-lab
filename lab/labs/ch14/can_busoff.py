#!/usr/bin/env python3
"""실습 14 3부: CAN 오류 제한 규칙과 버스 오프 공격을 계산으로 따라가 본다(버스나 장치는 쓰지 않는다).
규칙(Cho·Shin, CCS 2016이 정리한 CAN 규칙): 송신 오류 +8, 오류 없는 송신 -1,
TEC 128 이상이면 error-passive, 255를 넘으면 bus-off.
공격 프레임은 피해자와 같은 ID를 같은 시각에 보내되, 피해자가 1을 보내는 자리 하나에 0을 넣는다.
  1단계: 둘 다 error-active. 피해자의 오류 플래그가 공격 프레임도 깨뜨려 둘 다 +8, 재전송이 되풀이된다.
  2단계: 피해자만 error-passive. 공격자는 매 주기 한 번 끼어들고, 피해자는 +8 뒤 재전송 성공으로 -1.
사용: python3 can_busoff.py [--period-ms 10]"""
import argparse
p = argparse.ArgumentParser(); p.add_argument("--period-ms", type=float, default=10); a = p.parse_args()
v = at = 0; n = 0; log = []
while v < 128:                          # 1단계: 같은 프레임의 재전송이 연달아 충돌
    v += 8; at += 8; n += 1
log.append(f"1단계: 재전송 {n}번 만에 피해자 TEC {v}, 공격자 TEC {at} (둘 다 error-passive)")
v += 8; v -= 1; at -= 1                  # 피해자의 수동 오류 플래그는 공격 프레임을 못 깨뜨린다
log.append(f"  이어서 공격자는 송신 성공(-1)으로 TEC {at}, error-active로 복귀 / 피해자 TEC {v}")
k = 0
while v <= 255:                         # 2단계: 피해자의 주기 메시지마다 한 번씩
    v += 8; k += 1
    if v > 255: break
    v -= 1; at = max(at - 1, 0)
log.append(f"2단계: 피해자 주기 {k}번 만에 TEC {v} > 255 → bus-off (주기 {a.period_ms:g}ms면 약 {k * a.period_ms:g}ms)")
print("\n".join(log))
