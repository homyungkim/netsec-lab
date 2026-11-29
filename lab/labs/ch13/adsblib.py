"""실습 13 3부: ADS-B 위치(TC 11)·속도(TC 19) 메시지를 만드는 최소 인코더와 거리 계산.
인코딩은 Junzi Sun, "The 1090 Megahertz Riddle"(2판)의 CPR 식을 그대로 옮겼고,
만든 메시지는 pyModeS로 다시 풀어 같은 값이 나오는지 확인한다(check.sh).
"""
import math
from pyModeS.util import crc

NZ = 15
def _nl(lat):
    if abs(lat) >= 87: return 1
    a = 1 - math.cos(math.pi / (2 * NZ))
    return math.floor(2 * math.pi / math.acos(1 - a / math.cos(math.pi / 180 * abs(lat)) ** 2))

def cpr(lat, lon, odd):
    """위도·경도를 17비트 CPR 값 두 개로 바꾼다. odd=0 짝수 프레임, 1 홀수 프레임."""
    i = odd
    dlat = 360 / (4 * NZ - i)
    yz = math.floor(2 ** 17 * (lat % dlat) / dlat + 0.5)
    rlat = dlat * (yz / 2 ** 17 + math.floor(lat / dlat))
    dlon = 360 / max(_nl(rlat) - i, 1)
    xz = math.floor(2 ** 17 * (lon % dlon) / dlon + 0.5)
    return yz % 2 ** 17, xz % 2 ** 17

def _frame(icao, me_bits):
    body = "10001" + "101" + bin(int(icao, 16))[2:].zfill(24) + me_bits      # DF 17, CA 5
    zero = hex(int(body + "0" * 24, 2))[2:].upper().zfill(28)
    return hex(int(body + bin(crc(zero))[2:].zfill(24), 2))[2:].upper().zfill(28)

def position(icao, lat, lon, alt_ft, odd):
    n = round((alt_ft + 1000) / 25)                     # 25ft 단위, Q비트 = 1
    nb = bin(n)[2:].zfill(11)
    alt = nb[:7] + "1" + nb[7:]
    yz, xz = cpr(lat, lon, odd)
    me = bin(11)[2:].zfill(5) + "00" + "0" + alt + "0" + str(odd) + bin(yz)[2:].zfill(17) + bin(xz)[2:].zfill(17)
    return _frame(icao, me)

def velocity(icao, gs_kt, track_deg, vr_fpm=0):
    vew = gs_kt * math.sin(math.radians(track_deg)); vns = gs_kt * math.cos(math.radians(track_deg))
    sew, sns = int(vew < 0), int(vns < 0)
    vr = round(abs(vr_fpm) / 64) + 1
    me = (bin(19)[2:].zfill(5) + "001" + "0" + "0" + "000" + str(sew) + bin(round(abs(vew)) + 1)[2:].zfill(10)
          + str(sns) + bin(round(abs(vns)) + 1)[2:].zfill(10) + "1" + str(int(vr_fpm < 0)) + bin(vr)[2:].zfill(9)
          + "00" + "0" + "0000000")
    return _frame(icao, me)

C = 299_792_458.0
def ecef(lat, lon, alt_m):
    a, e2 = 6378137.0, 6.69437999014e-3
    la, lo = math.radians(lat), math.radians(lon)
    n = a / math.sqrt(1 - e2 * math.sin(la) ** 2)
    return ((n + alt_m) * math.cos(la) * math.cos(lo), (n + alt_m) * math.cos(la) * math.sin(lo), (n * (1 - e2) + alt_m) * math.sin(la))

def dist(p, q):
    return math.dist(ecef(*p), ecef(*q))

def nm(lat1, lon1, lat2, lon2):
    return dist((lat1, lon1, 0), (lat2, lon2, 0)) / 1852

# 실습용 수신국 세 곳 (김해 공항 주변의 가상 위치, 위도·경도·안테나 높이 m)
RX = [(35.18, 128.94, 30.0), (35.10, 129.10, 120.0), (35.30, 129.05, 400.0)]
