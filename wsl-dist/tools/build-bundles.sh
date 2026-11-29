#!/usr/bin/env bash
# images.lock에 적힌 이미지를 묶음별로 docker save → zstd 압축하고 SHA-256을 남긴다.
#   build-bundles.sh <출력 폴더> [릴리스]
set -euo pipefail
OUT="$1"; REL="${2:-2027.1}"; LOCK="$(dirname "$0")/images.lock"; mkdir -p "$OUT"
for b in $(grep -v '^#' "$LOCK" | awk 'NF{print $2}' | sort -u); do
  imgs="$(grep -v '^#' "$LOCK" | awk -v b="$b" '$2==b{print $1}')"
  missing=""; for i in $imgs; do docker image inspect "$i" >/dev/null 2>&1 || missing="$missing $i"; done
  [ -n "$missing" ] && { echo "[$b] 건너뜀, 없는 이미지:$missing"; continue; }
  f="$OUT/netsec-$b-$REL.tar.zst"
  docker save $imgs | zstd -T0 -${ZSTD_LEVEL:-19} -q -o "$f" -f
  (cd "$OUT" && sha256sum "$(basename "$f")" > "$(basename "$f").sha256")
  echo "[$b] $(du -h "$f" | cut -f1)  $(echo $imgs | wc -w)개 이미지"
done
