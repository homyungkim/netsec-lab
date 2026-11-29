#!/usr/bin/env bash
# 실습 10 확인: 데이터 생성 -> Zeek 플로우 -> 학습 -> B는 잘 잡고 C는 덜 잡는지
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
docker compose -f compose.yaml -f labs/ch05/compose.yaml up -d extsvc-tls >/dev/null 2>&1; sleep 2
bash labs/ch10/gen_flows.sh
bash labs/ch10/evade.sh
for p in A B C D; do
  rm -rf captures/ch10/$p; mkdir -p captures/ch10/$p
  docker run --rm -v "$PWD/captures:/captures" -w /captures/ch10/$p --entrypoint zeek zeek/zeek:8.0 -C -r ../$p.pcap >/dev/null 2>&1
done
docker run --rm -v "$PWD:/lab:ro" -v "$PWD/captures:/captures" --entrypoint python3 netsec-lab/ch10-ml:2027.1 /lab/labs/ch10/train.py /captures/ch10 | sed 's/^/    /'
read tb fb < captures/ch10/result_B.txt; read tc fc < captures/ch10/result_C.txt
awk "BEGIN{exit !($tb >= 0.8)}" && ok "노골적 공격 탐지율 80% 이상 ($tb)" || ng "B 탐지율 낮음 ($tb)"
awk "BEGIN{exit !($tc < $tb)}" && ok "위장 공격은 탐지율이 떨어짐 ($tc < $tb) — 우회 시연 성공" || ng "C 탐지율이 떨어지지 않음 ($tc)"
for m in iforest knn; do
  docker run --rm -v "$PWD:/lab:ro" -v "$PWD/captures:/captures" --entrypoint python3 netsec-lab/ch10-ml:2027.1 /lab/labs/ch10/anomaly.py /captures/ch10 B C D --model $m | sed 's/^/    /'
done
r() { awk -v p="$2" '$1==p{print $2}' captures/ch10/result_$1.txt; }   # 구간 p의 탐지율
lc=$(r knn C); ld=$(r knn D); ib=$(r iforest B)
awk "BEGIN{exit !($lc > $tc)}" && ok "정상만 학습한 거리 기반 이상 탐지(kNN)가 위장 공격 C를 지도 학습보다 많이 잡음 ($lc > $tc)" || ng "kNN C 탐지율 ($lc)"
awk "BEGIN{exit !($ib < 0.5)}" && ok "Isolation Forest는 A에서 변하지 않던 특징을 못 써 스캔을 놓침 (B $ib)" || ng "IF B 탐지율 ($ib)"
awk "BEGIN{exit !($ld < $lc)}" && ok "탐지를 피하도록 바꾼 공격 D에서 kNN 탐지율이 떨어짐 ($ld < $lc)" || ng "D 탐지율이 떨어지지 않음 ($ld)"
summary
