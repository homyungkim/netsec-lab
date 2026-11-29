#!/usr/bin/env bash
# WSL 배포판 rootfs tar를 만든다.
#   build-rootfs.sh <학생 배포본 폴더> <출력 tar 경로>
# 프록시 CA가 필요한 빌드 환경이면 PROXY_CA_FILE=경로 를 함께 준다(배포판에는 남지 않는다).
set -euo pipefail
REL="$(cd "$1" && pwd)"; OUT="$2"; HERE="$(cd "$(dirname "$0")/../rootfs" && pwd)"
CTX="$(mktemp -d)"; cp -a "$HERE/." "$CTX/"; cp -a "$REL" "$CTX/lab"; cp "$(dirname "$0")/images.lock" "$CTX/lab/images.lock"
# Windows(Git Bash)에서는 docker.exe가 /tmp/... 같은 MSYS 경로를 모르므로 Windows 경로로 바꿔 넘긴다.
dpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else echo "$1"; fi; }
CA="${PROXY_CA_FILE:-}"; [ -n "$CA" ] && CA="$(dpath "$CA")"
sec=(); [ -n "$CA" ] && sec=(--secret "id=proxyca,src=$CA")
docker build --network host ${BASE_IMAGE:+--build-arg BASE=$BASE_IMAGE} ${HTTPS_PROXY:+--build-arg HTTPS_PROXY=$HTTPS_PROXY} "${sec[@]}" -t netsec-lab/wsl-rootfs:dev "$(dpath "$CTX")"
cid="$(docker create netsec-lab/wsl-rootfs:dev)"; docker export "$cid" -o "$(dpath "$OUT")"; docker rm "$cid" >/dev/null
rm -rf "$CTX"; echo "rootfs: $OUT ($(du -h "$OUT" | cut -f1))"
