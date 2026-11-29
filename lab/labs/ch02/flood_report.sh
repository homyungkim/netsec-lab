#!/usr/bin/env bash
# 실습 2: 미러 포트 캡처에서 SYN 플러드의 모양을 센다.
#   bash labs/ch02/flood_report.sh captures/ch02/flood-1.pcap
# 출력: SYN, SYN-ACK, RST, 핸드셰이크를 마친 ACK 수, SYN을 보낸 출발지 수와 상위 3곳
cd "$(dirname "$0")/../.."
P=${1:?캡처 파일을 준다. 예: captures/ch02/flood-1.pcap}
F=/captures/${P#captures/}
docker compose exec -T router sh -c "
  c() { tshark -r $F -Y \"\$1\" 2>/dev/null | wc -l; }
  echo \"SYN      \$(c 'tcp.flags==0x002')\"
  echo \"SYN-ACK  \$(c 'tcp.flags==0x012')\"
  echo \"RST      \$(c 'tcp.flags.reset==1')\"
  echo \"ACK(완료) \$(c 'tcp.flags==0x010 && tcp.seq==1 && tcp.ack==1 && tcp.len==0')\"
  tshark -r $F -Y 'tcp.flags==0x002' -T fields -e ip.src 2>/dev/null | sort | uniq -c | sort -rn > /tmp/src.txt
  echo \"SYN 출발지 \$(wc -l < /tmp/src.txt)곳, 많이 보낸 순:\"; head -3 /tmp/src.txt
"
