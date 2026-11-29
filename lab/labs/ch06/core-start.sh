#!/bin/bash
# 실습 6 (초안): Open5GS NF 전체를 한 컨테이너에서 띄운다.
# AMF의 NGAP 주소와 UPF의 GTP-U 주소만 컨테이너 IP(10.60.0.10)로 바꾸고 나머지는 기본값을 쓴다.
set -e
ETC=/opt/open5gs/etc/open5gs
sed -i 's/mongodb:\/\/localhost/mongodb:\/\/10.60.0.5/' $ETC/*.yaml
sed -i '/ngap:/,/server:/!b;n;s/address: .*/address: 10.60.0.10/' $ETC/amf.yaml
sed -i '/gtpu:/,/server:/!b;n;s/address: .*/address: 10.60.0.10/' $ETC/upf.yaml
# 실습 6-2: SUCI 보호 방식 A용 홈망 개인키. TS 33.501 부록 C.4.3의 시험 키다(공개키 5a8d3886...a650, ue.yaml과 짝).
# udm.yaml이 가리키는 curve25519 키 파일 자리에 덮어쓴다. (2026-11-27 추가, 노트북 검증 전)
HNET=$(grep -o '/[^ ]*curve25519-1.key' $ETC/udm.yaml | head -1)
if [ -n "$HNET" ]; then
  mkdir -p "$(dirname "$HNET")"
  printf -- '-----BEGIN PRIVATE KEY-----\nMC4CAQAwBQYDK2VuBCIEIMU8IiCLYYYLBsYuVAanszDCtXeqVViYFRDRKCR9OL0d\n-----END PRIVATE KEY-----\n' > "$HNET"
fi
# 시험 가입자 1명 (PLMN 999-70, 시험용 망 번호). K는 TS 35.208 시험 세트 1의 값, OPc는 UERANSIM 기본 설정의 값이다.
open5gs-dbctl --db_uri=mongodb://10.60.0.5/open5gs add 999700000000001 465B5CE8B199B49FAA5F0A2EE238A6BC E8ED289DEBA952E4283B54E88E6183CA || true
ip tuntap add name ogstun mode tun 2>/dev/null || true
ip addr add 10.45.0.1/16 dev ogstun 2>/dev/null || true
ip link set ogstun up
for nf in nrfd scpd amfd smfd upfd ausfd udmd udrd pcfd nssfd bsfd; do
  open5gs-$nf >/captures/ch06-$nf.log 2>&1 &
  sleep 0.5
done
wait
