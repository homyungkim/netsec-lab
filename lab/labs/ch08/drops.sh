#!/usr/bin/env bash
# 실습 8: Cilium 에이전트 안의 hubble 명령으로 shop 네임스페이스의 차단(DROPPED) 흐름을 본다.
# 정책이 막은 패킷은 해당 파드가 있는 노드의 에이전트에 기록되므로 노드마다 묻는다.
for p in $(kubectl -n kube-system get pod -l k8s-app=cilium -o name); do
  kubectl -n kube-system exec "$p" -c cilium-agent -- \
    hubble observe --namespace shop --verdict DROPPED --last 50 -o compact 2>/dev/null
done | sort -u | tail -${1:-6}
