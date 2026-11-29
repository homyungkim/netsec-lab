#!/usr/bin/env bash
# 실습 안내서 PDF 만들기: docs/NetSecLab-Guide-<버전>.md → .pdf
# 필요: pandoc, Chrome(또는 Chromium), 한글 글꼴(fonts-noto-cjk)
set -euo pipefail
VER=${1:?버전}
cd "$(dirname "$0")"
SRC=NetSecLab-Guide-$VER.md OUT=NetSecLab-Guide-$VER.pdf
pandoc "$SRC" -f markdown-implicit_figures -s --embed-resources --css guide.css \
  --metadata title="NetSec Lab 실습 안내서" --metadata pagetitle="NetSec Lab 실습 안내서" \
  -V title= -o guide.html
CH=$(command -v google-chrome || command -v chromium || command -v chromium-browser)
"$CH" --headless --no-sandbox --disable-gpu --no-pdf-header-footer --print-to-pdf="$PWD/$OUT" "file://$PWD/guide.html"
rm -f guide.html
ls -l "$OUT"
