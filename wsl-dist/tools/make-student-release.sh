#!/usr/bin/env bash
# 교재 저장소의 실습실(netsec-lab)에서 학생 배포본을 만든다.
#   make-student-release.sh <원본 netsec-lab 폴더> <출력 폴더>
# - instructor/, 검증 로그, captures 내용은 넣지 않는다.
# - compose의 build: 줄을 지워 미리 만든 이미지만 쓰게 한다.
# - 모범 답안(instructor/)에 기대는 확인 스크립트를 목록으로 알린다(2단계에서 학생용으로 나눔).
set -euo pipefail
SRC="$(cd "$1" && pwd)"; OUT="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"
rm -rf "$OUT"; mkdir -p "$OUT"
tar -C "$SRC" --exclude='./instructor' --exclude='./captures/*' --exclude='./verify-*.log' \
    --exclude='*.pyc' --exclude='__pycache__' -cf - . | tar -C "$OUT" -xf -
mkdir -p "$OUT/captures"
find "$OUT" -name 'compose.yaml' -o -name '*.yaml' -path '*/labs/*' | while read -r f; do
  grep -q '^\s*build:' "$f" && sed -i '/^\s*build:/d' "$f" && echo "build 제거: ${f#$OUT/}" || true
done
sed -i '/^\s*build:/d' "$OUT/compose.yaml"
cp "$HERE/images.lock" "$OUT/images.lock"
echo; echo "모범 답안에 기대는 확인 스크립트:"
grep -rln 'instructor/' "$OUT/labs" "$OUT/checks" "$OUT/scripts" 2>/dev/null | sed "s#^$OUT/#  #" || true
echo; echo "학생 배포본: $OUT ($(find "$OUT" -type f | wc -l)개 파일)"
