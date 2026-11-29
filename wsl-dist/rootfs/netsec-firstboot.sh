#!/usr/bin/env bash
# 설치 프로그램이 배포판을 가져온 직후 root로 한 번 실행한다.
#   firstboot.sh [오프라인 묶음 폴더(WSL 경로)]
set -euo pipefail
for i in $(seq 1 60); do systemctl is-active --quiet docker && break; sleep 1; done
systemctl is-active --quiet docker || { echo "[오류] Docker Engine이 시작되지 않았습니다."; exit 2; }
sudo -u student -H netsec init
if [ -n "${1:-}" ] && ls "$1"/*.tar.zst >/dev/null 2>&1; then
  sudo -u student -H netsec load "$1"
else
  echo "오프라인 묶음이 없어 레지스트리에서 받습니다."; sudo -u student -H netsec pull
fi
sudo -u student -H NETSEC_QUIET=1 netsec doctor || true
