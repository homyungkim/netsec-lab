#!/usr/bin/env bash
# 결과 폴더 captures/ch01~ch15를 실습 계정 소유로 미리 만들어 둔다.
# 컨테이너는 root로 파일을 쓴다. 컨테이너가 폴더를 먼저 만들면 그 폴더는 root 소유가 되어,
# Linux와 netsec-lab 배포판(Docker Engine)에서는 실습 계정이 그 안에 폴더를 만들거나 지우지 못한다.
# 이미 root 소유가 된 폴더가 있으면 실습 이미지(labtools)로 소유자를 되돌린다.
#   bash scripts/captures-dirs.sh
cd "$(dirname "$0")/.."
mk() { mkdir -p captures 2>/dev/null; for n in $(seq -w 1 15); do mkdir -p "captures/ch$n" 2>/dev/null; done; }
mk
[ "$(id -u)" = 0 ] && exit 0
if [ -n "$(find captures -maxdepth 3 -type d ! -user "$(id -u)" -print -quit 2>/dev/null)" ]; then
  docker run --rm -v "$PWD/captures:/c" --entrypoint chown netsec-lab/labtools:2027.1 -R "$(id -u):$(id -g)" /c >/dev/null 2>&1 || true
  mk
fi
exit 0
