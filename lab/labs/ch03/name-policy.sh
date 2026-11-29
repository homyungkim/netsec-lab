#!/usr/bin/env bash
# 실습 3 방어: 사설 CA에 발급 이름 허용 목록을 건다.
# 허용 목록에 없는 이름(예: intra.hanbit.test)은 CA가 주문 단계에서 거부한다.
# step-ca는 authority.policy 의 x509.allow.dns 로 발급 이름을 제한한다.
#
# 노트북 호스트에서 실행한다(ca 컨테이너에는 jq가 없어 labtools로 고친다).
#   bash labs/ch03/name-policy.sh apply     # 허용 목록 적용
#   bash labs/ch03/name-policy.sh restore    # 원래대로
set -e
cd "$(dirname "$0")/../.."
C="-f compose.yaml -f labs/ch03/compose.yaml"
VOL="$(docker volume ls --format '{{.Name}}' | grep -E 'ca-data$' | head -1)"
case "${1:-apply}" in
  apply)
    docker compose $C exec -T ca sh -c '[ -f /home/step/config/ca.json.nopolicy ] || cp /home/step/config/ca.json /home/step/config/ca.json.nopolicy'
    docker run --rm -v "$VOL":/step netsec-lab/labtools:2027.1 sh -c \
      'jq ".authority.policy={x509:{allow:{dns:[\"www.hanbit.test\",\"*.corp.hanbit.test\"]},allowWildcardNames:true}}" /step/config/ca.json > /tmp/x && mv /tmp/x /step/config/ca.json'
    docker compose $C restart ca >/dev/null
    echo "[ch03] 발급 이름 허용 목록 적용: www.hanbit.test, *.corp.hanbit.test"
    ;;
  restore)
    docker compose $C exec -T ca sh -c 'cp -f /home/step/config/ca.json.nopolicy /home/step/config/ca.json 2>/dev/null || true'
    docker compose $C restart ca >/dev/null
    echo "[ch03] 허용 목록 제거(원래 상태)"
    ;;
esac
