# 장별 확인 스크립트가 함께 쓰는 함수
pass=0; fail=0
ok()  { echo "[통과] $1"; pass=$((pass+1)); }
ng()  { echo "[실패] $1"; fail=$((fail+1)); }
x()   { docker compose exec -T "$@" ; }
summary() { echo; echo "통과 $pass / 실패 $fail"; [ "$fail" -eq 0 ]; }
# 앞 장 실습에서 붙인 추가 컨테이너를 걷어내고 기본 실습실 상태로 돌린다.
lab_base() { docker compose -f compose.yaml up -d --remove-orphans >/dev/null 2>&1; sleep 3; }
