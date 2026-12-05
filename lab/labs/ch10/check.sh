#!/usr/bin/env bash
# 실습 10 확인: 데이터 생성 -> Zeek 플로우 -> 학습 -> B는 잘 잡고 C는 덜 잡는지
# 1·2번은 내 캡처(captures/ch10)로, 3~5번은 기준 캡처(captures/ch10-ref)로 판정한다.
# 이상 탐지의 경계는 A의 가장 드문 플로우 두세 개로 정해져 내 캡처로는 실행마다 결과가 흔들리기 때문이다.
cd "$(dirname "$0")/../.." && . checks/lib.sh
lab_base
docker compose -f compose.yaml -f labs/ch05/compose.yaml up -d extsvc-tls >/dev/null 2>&1; sleep 2
bash labs/ch10/gen_flows.sh
bash labs/ch10/evade.sh
for p in A B C D; do
  rm -rf captures/ch10/$p; mkdir -p captures/ch10/$p
  docker run --rm -v "$PWD/captures:/captures" -w /captures/ch10/$p --entrypoint zeek zeek/zeek:8.0 -C -r ../$p.pcap >/dev/null 2>&1
done
ml() { docker run --rm -v "$PWD:/lab:ro" -v "$PWD/captures:/captures" --entrypoint python3 netsec-lab/ch10-ml:2027.1 "$@"; }   # 본문의 $ML
ml /lab/labs/ch10/train.py /captures/ch10 | sed 's/^/    /'
read tb fb < captures/ch10/result_B.txt; read tc fc < captures/ch10/result_C.txt
awk "BEGIN{exit !($tb >= 0.8)}" && ok "노골적 공격 탐지율 80% 이상 ($tb)" || ng "B 탐지율 낮음 ($tb)"
awk "BEGIN{exit !($tc < $tb)}" && ok "위장 공격은 탐지율이 떨어짐 ($tc < $tb) — 우회 시연 성공" || ng "C 탐지율이 떨어지지 않음 ($tc)"

bash labs/ch10/use-reference.sh | sed 's/^/    /'
REF=captures/ch10-ref
ml /lab/labs/ch10/train.py /captures/ch10-ref >/dev/null   # 3번 비교용: 기준 캡처에서 지도 학습의 C 탐지율
read rtc rfc < $REF/result_C.txt
for m in iforest knn; do
  ml /lab/labs/ch10/anomaly.py /captures/ch10-ref B C D --model $m | sed 's/^/    /'
done
r() { awk -v p="$3" '$1==p{print $2}' "$1/result_$2.txt"; }   # 폴더 $1, 모델 $2, 구간 $3의 탐지율
lc=$(r $REF knn C); ld=$(r $REF knn D); ib=$(r $REF iforest B)
awk "BEGIN{exit !($lc > $rtc)}" && ok "정상만 학습한 거리 기반 이상 탐지(kNN)가 위장 공격 C를 지도 학습보다 많이 잡음 ($lc > $rtc) — 기준 캡처" || ng "kNN C 탐지율 ($lc) — 기준 캡처"
awk "BEGIN{exit !($ib < 0.5)}" && ok "Isolation Forest는 A에서 변하지 않던 특징을 못 써 스캔을 놓침 (B $ib) — 기준 캡처" || ng "IF B 탐지율 ($ib) — 기준 캡처"
awk "BEGIN{exit !($ld < $lc)}" && ok "탐지를 피하도록 바꾼 공격 D에서 kNN 탐지율이 떨어짐 ($ld < $lc) — 기준 캡처" || ng "D 탐지율이 떨어지지 않음 ($ld) — 기준 캡처"

# 내 캡처의 kNN 결과는 판정 없이 참고로만 보여 준다
thr=$(ml /lab/labs/ch10/anomaly.py /captures/ch10 C D --model knn | sed -n 's/.*경계 점수 //p' | cut -d' ' -f1)
pct() { awk -v v="$1" 'BEGIN{printf "%.0f%%", v*100}'; }
echo "[참고] 내 캡처: kNN 경계 점수 $thr, C 탐지율 $(pct "$(r captures/ch10 knn C)"), D 탐지율 $(pct "$(r captures/ch10 knn D)") (기준 캡처와 크게 다르면 본문 막히는 곳 참고)"
summary
