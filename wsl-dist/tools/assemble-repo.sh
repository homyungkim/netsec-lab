#!/usr/bin/env bash
# GitHub 저장소(homyungkim/netsec-lab)에 올릴 폴더를 만든다.
#   assemble-repo.sh <원본 netsec-lab> <wsl-dist> <출력 폴더>
set -euo pipefail
SRC="$1"; WD="$(cd "$2" && pwd)"; OUT="$3"
rm -rf "$OUT"; mkdir -p "$OUT/.github/workflows" "$OUT/wsl-dist"
bash "$WD/tools/make-student-release.sh" "$SRC" "$OUT/lab" >/dev/null
touch "$OUT/lab/captures/.gitkeep"
cp -a "$WD/rootfs" "$WD/windows" "$OUT/wsl-dist/"
mkdir -p "$OUT/wsl-dist/tools"
cp "$WD/tools/"*.sh "$WD/tools/images.lock" "$OUT/wsl-dist/tools/"
cp "$WD/github/release.yml" "$OUT/.github/workflows/release.yml"
cp "$WD/repo-files/README.md" "$WD/repo-files/.gitignore" "$OUT/"
# 줄바꿈: 셸 스크립트는 LF로 고정(Windows에서 내려받아도 깨지지 않게)
printf '*.sh text eol=lf\nnetsec text eol=lf\n*.yaml text eol=lf\n*.yml text eol=lf\n*.py text eol=lf\n*.conf text eol=lf\n*.nft text eol=lf\n*.ps1 text eol=crlf\n*.iss text eol=crlf\n' > "$OUT/.gitattributes"
echo "저장소 폴더: $OUT ($(find "$OUT" -type f | wc -l)개 파일, $(du -sh "$OUT" | cut -f1))"
