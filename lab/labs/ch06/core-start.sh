#!/bin/bash
# 실습 6: Open5GS NF 열한 개를 한 컨테이너에서 띄운다(학습용 단순화).
# 설정은 labs/ch06/o5gs/*.yaml. NF마다 루프백 주소를 따로 쓰고, 기지국이 닿아야 하는 NGAP(AMF)과
# GTP-U(UPF)만 컨테이너 주소 10.60.0.10에 연다. NF 로그는 captures/ch06/<NF>d.log 에 따로 쌓인다.
# 가입자는 mongo 컨테이너가 처음 뜰 때 labs/ch06/subscriber.js 로 들어간다.
set -e
mkdir -p /captures/ch06
# 실습 6-2: SUCI 보호 방식 A용 홈망 개인키. TS 33.501 부록 C.4.3의 시험 키다(공개키 5a8d3886...a650, ue.yaml과 짝).
HNET=/opt/open5gs/etc/open5gs/hnet/curve25519-1.key
mkdir -p "$(dirname "$HNET")"
printf -- '-----BEGIN PRIVATE KEY-----\nMC4CAQAwBQYDK2VuBCIEIMU8IiCLYYYLBsYuVAanszDCtXeqVViYFRDRKCR9OL0d\n-----END PRIVATE KEY-----\n' > "$HNET"
# UPF 쪽 터널 끝(10.45.0.1). 단말의 uesimtun0 이 이 주소까지 닿는다.
grep -q ogstun /proc/net/dev || ip tuntap add name ogstun mode tun
ip addr replace 10.45.0.1/16 dev ogstun
ip link set ogstun up
# NRF와 SCP가 먼저 떠야 다른 NF가 자신을 등록한다.
for nf in nrf scp amf smf upf ausf udm udr pcf nssf bsf; do
  /opt/open5gs/bin/open5gs-${nf}d -c /lab-ch06/o5gs/$nf.yaml >/dev/null 2>&1 &
  sleep 0.5
done
echo "Open5GS NF 11개 시작. 로그: captures/ch06/*d.log"
wait -n; echo "[오류] NF 하나가 종료됐다. captures/ch06/*d.log 를 확인한다."; exit 1
