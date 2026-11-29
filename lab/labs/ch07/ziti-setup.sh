#!/usr/bin/env bash
# 실습 7 (나): OpenZiti로 files 서비스 하나만 remote에 내준다. 사용법: ziti-setup.sh up | down | revoke | grant
#   신원 둘: remote(속성 #staff), files-host(속성 #files-hosts)
#   서비스 files: remote 쪽에서는 127.0.0.1:18080, 실제 목적지는 10.20.30.20:8080 (host.v1 설정)
#   정책: #staff 는 files 를 Dial, #files-hosts 는 files 를 Bind
. "$(dirname "$0")/lib.sh"
ZPW=lab-only-ziti-2027
login="ziti edge login ziti.netsec.test:1280 -u admin -p $ZPW -y >/dev/null"
enroll() {  # 신원 이름, 속성, 대상 노드
  run ziti "$login; ziti edge delete identity $1 >/dev/null 2>&1; ziti edge create identity $1 -a $2 -o /tmp/$1.jwt >/dev/null && cat /tmp/$1.jwt" | put $3 /tmp/$1.jwt
  run $3 "ziti edge enroll /tmp/$1.jwt -o /tmp/$1.json >/dev/null 2>&1 && rm -f /tmp/$1.jwt" && echo "[ziti] 신원 $1 등록 -> $3"
}
case "${1:-up}" in
up)
  for i in $(seq 1 60); do run ziti "$login" 2>/dev/null && break; sleep 2; done
  run ziti "$login
    ziti edge delete service files >/dev/null 2>&1; ziti edge delete config files-host.v1 >/dev/null 2>&1
    ziti edge delete service-policy files-dial >/dev/null 2>&1; ziti edge delete service-policy files-bind >/dev/null 2>&1
    ziti edge create config files-host.v1 host.v1 '{\"protocol\":\"tcp\",\"address\":\"10.20.30.20\",\"port\":8080}' >/dev/null
    ziti edge create service files --configs files-host.v1 >/dev/null
    ziti edge create service-policy files-bind Bind --service-roles '@files' --identity-roles '#files-hosts' >/dev/null
    ziti edge create service-policy files-dial Dial --service-roles '@files' --identity-roles '#staff' >/dev/null
    ziti edge create edge-router-policy all-ids --edge-router-roles '#all' --identity-roles '#all' >/dev/null 2>&1
    ziti edge create service-edge-router-policy all-svcs --edge-router-roles '#all' --service-roles '#all' >/dev/null 2>&1
    true" && echo "[ziti] 서비스 files 와 정책 2개 생성"
  enroll files-host files-hosts ziti-host
  enroll remote staff remote
  run_bg ziti-host "ziti tunnel host --identity /tmp/files-host.json > /tmp/tunnel.log 2>&1"
  run_bg remote "ziti tunnel proxy --identity /tmp/remote.json files:18080 > /tmp/tunnel.log 2>&1"
  for i in $(seq 1 30); do run remote "curl -sf -o /dev/null http://127.0.0.1:18080/" && break; sleep 2; done
  run remote "curl -s http://127.0.0.1:18080/ | grep -o 'budget-2027.txt' | head -1" | grep -q budget && echo "[ziti] remote에서 files 서비스 접근 확인" ;;
revoke) run ziti "$login; ziti edge update identity remote -a guest" && echo "[ziti] remote의 속성을 guest로 바꿈(Dial 권한 없음)" ;;
grant)  # proxy 모드 터널러는 한 번 잃은 서비스를 다시 열지 않으므로 다시 띄운다.
  run ziti "$login; ziti edge update identity remote -a staff" && echo "[ziti] remote의 속성을 staff로 되돌림"
  run remote "pkill -f '^ziti tunnel proxy' 2>/dev/null; true"; sleep 1
  run_bg remote "ziti tunnel proxy --identity /tmp/remote.json files:18080 > /tmp/tunnel.log 2>&1"
  for i in $(seq 1 30); do run remote "curl -sf -o /dev/null http://127.0.0.1:18080/" && break; sleep 2; done ;;
down)
  run remote "pkill -f '^ziti tunnel proxy' 2>/dev/null; rm -f /tmp/*.json; true"
  run ziti-host "pkill -f '^ziti tunnel host' 2>/dev/null; rm -f /tmp/*.json; true"; echo "[ziti] 터널러 내림" ;;
esac
