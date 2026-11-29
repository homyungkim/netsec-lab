#!/usr/bin/env bash
# 실습 8 확인 스크립트 (11항목). up.sh 뒤에 돌린다. 정책을 지우고 시작해 처음 상태에서 다시 잰다.
cd "$(dirname "$0")"
pass=0; n=0
ok() { n=$((n+1)); if [ "$1" = 0 ]; then pass=$((pass+1)); echo "[통과] $n $2"; else echo "[실패] $n $2"; fi; }
code() { kubectl -n shop exec "$1" -- sh -c "curl -s -m 3 -o /dev/null -w '%{http_code}' http://$2/ || true" 2>/dev/null; }
bdb() { kubectl -n shop exec backend -- sh -c "wget -q -T 3 -O /dev/null http://db/ && echo 200 || echo 000" 2>/dev/null; }
# 클러스터가 없으면 "막힌다" 항목들이 거짓으로 통과하므로 여기서 멈춘다.
kubectl -n shop get pod intruder >/dev/null 2>&1 || { echo "[실패] 0 netsec-ch08 클러스터나 shop 파드가 없음(netsec lab ch08 먼저)"; echo "통과 0 / 11"; exit 1; }
kubectl -n shop delete cnp --all >/dev/null 2>&1; sleep 3
cilium status --wait --wait-duration 2m >/dev/null 2>&1; ok $? "Cilium 에이전트와 오퍼레이터가 준비됨"
[ "$(code intruder db)" = 200 ]; ok $? "정책 전: intruder가 db에 바로 닿는다(200)"
kubectl apply -f policy.yaml >/dev/null; sleep 5
[ "$(code intruder db)" != 200 ]; ok $? "정책 후: intruder -> db 가 막힌다"
[ "$(code intruder backend)" = 200 ]; ok $? "정책 후: frontend 라벨인 intruder -> backend 는 여전히 허용"
[ "$(bdb)" = 200 ]; ok $? "정책 후: backend -> db 는 허용"
bash drops.sh 50 | grep -q "intruder.*db.*DROPPED\|intruder.*-> shop/db"; ok $? "Hubble에 intruder -> db 차단(DROPPED) 기록"
# --- 추천 실습: 메타데이터 SSRF와 나가는 방향 차단 ---
kubectl -n shop wait --for=condition=Ready pod/metadata --timeout=90s >/dev/null 2>&1
[ "$(code intruder metadata)" = 200 ]; ok $? "SSRF 전: intruder가 메타데이터 서비스에 닿는다(200)"
kubectl -n shop exec intruder -- sh -c "curl -s -m 3 http://metadata/latest/meta-data/iam/security-credentials/shop-node-role" 2>/dev/null | grep -q ASIAEXAMPLELABKEY; ok $? "SSRF 전: intruder가 임시 자격 증명을 빼냄"
EG=../../instructor/ch08/egress.yaml; [ -f "$EG" ] || EG=egress.yaml   # 학생판: 학생이 채운 egress.yaml
kubectl apply -f "$EG" >/dev/null 2>&1; sleep 6
[ "$(code intruder metadata)" != 200 ]; ok $? "egress 기본 거부 후: intruder -> 메타데이터 차단"
[ "$(code intruder backend)" = 200 ]; ok $? "egress 기본 거부 후: 정상 경로 frontend -> backend 유지"
[ "$(bdb)" = 200 ]; ok $? "egress 기본 거부 후: backend -> db 유지"

echo "통과 $pass / $n"
[ "$pass" = "$n" ]
