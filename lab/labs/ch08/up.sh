#!/usr/bin/env bash
# 실습 8: kind 클러스터 + Cilium + 예제 앱을 올린다.
# 이 실습만 기본 실습실 밖(호스트의 Docker)에서 돈다. 공격 트래픽은 클러스터 안의 파드끼리만 오간다.
# 필요: kind v0.30 이상, kubectl, cilium CLI v0.18 이상, Docker에 RAM 여유 4GB
set -euo pipefail
cd "$(dirname "$0")"
CILIUM_VERSION="${CILIUM_VERSION:-1.20.5}"
kind get clusters 2>/dev/null | grep -qx netsec-ch08 || kind create cluster --config kind-config.yaml
cilium status >/dev/null 2>&1 || cilium install --version "$CILIUM_VERSION" --set kubeProxyReplacement=true --set hubble.enabled=true ${CILIUM_EXTRA:-}
cilium status --wait --wait-duration 5m >/dev/null
echo "[ch08] Cilium $CILIUM_VERSION 준비됨"
kubectl apply -f app.yaml >/dev/null
kubectl apply -f metadata.yaml >/dev/null
kubectl -n shop wait --for=condition=Ready pod --all --timeout=180s >/dev/null
echo "[ch08] shop 네임스페이스 파드 5개 준비됨(frontend·backend·db·intruder·metadata)"
kubectl -n shop get pod -o wide
