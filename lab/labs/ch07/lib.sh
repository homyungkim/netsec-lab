# 실습 7 스크립트 공통 함수. run 노드 명령 / run_bg 노드 명령 / put 노드 경로(표준 입력을 파일로)
# LAB_RUNNER 에 다른 정의를 담은 파일을 주면 그것을 쓴다(교재 검증용 네트워크 네임스페이스 등).
cd "$(dirname "$0")/../.." || exit 1
C="docker compose -f compose.yaml -f labs/ch07/compose.yaml"
run()    { n=$1; shift; $C exec -T "$n" sh -c "$*"; }
run_bg() { n=$1; shift; $C exec -d "$n" sh -c "$*"; }
put()    { $C exec -T "$1" sh -c "umask 077; cat > $2"; }
[ -n "${LAB_RUNNER:-}" ] && . "$LAB_RUNNER"
