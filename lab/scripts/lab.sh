#!/usr/bin/env bash
# 실습실 편의 명령 (macOS·Linux·WSL2·Git Bash)
#   bash scripts/lab.sh up            기본 실습실 올리기 (처음에는 이미지 빌드로 5~10분)
#   bash scripts/lab.sh up ch03       기본 + 3장 구성
#   bash scripts/lab.sh check [chNN]  기본 점검 또는 장별 확인 스크립트 실행
#   bash scripts/lab.sh reset         추가 구성과 캡처를 지우고 기본 상태로
#   bash scripts/lab.sh down          모두 내리기
#   bash scripts/lab.sh shell attacker  컨테이너 셸 열기
cd "$(dirname "$0")/.."
files="-f compose.yaml"
[ -n "${2:-}" ] && [ -f "labs/$2/compose.yaml" ] && files="$files -f labs/$2/compose.yaml"
case "${1:-}" in
  up)    bash scripts/captures-dirs.sh; docker compose $files up -d --build ;;
  check) if [ -n "${2:-}" ]; then bash "labs/$2/check.sh"; else bash checks/base.sh; fi ;;
  reset) docker compose down --remove-orphans -v; bash scripts/captures-dirs.sh; rm -rf captures/*/; bash scripts/captures-dirs.sh; docker compose up -d ;;
  down)  docker compose down --remove-orphans ;;
  shell) docker compose exec "${2:-attacker}" bash ;;
  *)     sed -n '2,9p' "$0" ;;
esac
