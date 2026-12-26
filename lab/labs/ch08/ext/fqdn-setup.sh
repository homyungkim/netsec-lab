#!/usr/bin/env bash
# 과제 8-3 준비: 클러스터 밖 서버 두 대(partner, evil)를 실행하고 CoreDNS에 이름을 등록한다.
# 되돌리기: docker rm -f partner evil (CoreDNS 설정은 클러스터를 지우면 함께 사라진다)
set -euo pipefail
for n in partner evil; do
  docker rm -f "$n" >/dev/null 2>&1 || true
  docker run -d --name "$n" --network kind nginx:1.28-alpine >/dev/null
done
ip_of() { docker inspect -f '{{.NetworkSettings.Networks.kind.IPAddress}}' "$1"; }
P=$(ip_of partner); E=$(ip_of evil)
# Corefile에서 앞에 넣은 hosts 묶음이 있으면 빼고, ready 줄 뒤에 새로 넣는다
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}' |
  sed '/^ *hosts {$/,/^ *}$/d' |
  sed "s|^\( *\)ready *$|\1ready\n\1hosts {\n\1  $P api.partner.test\n\1  $E evil.example.test\n\1  fallthrough\n\1}|" > /tmp/Corefile.lab
kubectl -n kube-system create configmap coredns --from-file=Corefile=/tmp/Corefile.lab --dry-run=client -o yaml |
  kubectl replace -f - >/dev/null
kubectl -n kube-system rollout restart deployment coredns >/dev/null
kubectl -n kube-system rollout status deployment coredns --timeout=90s >/dev/null
echo "[ch08] api.partner.test = $P, evil.example.test = $E"
