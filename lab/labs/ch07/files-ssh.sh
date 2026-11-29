#!/usr/bin/env bash
# 실습 7 (학생 작성): 두 번째 서비스 files-ssh(10.20.30.20:22)를 만들고,
# 관리자 신원(#admins)에게만 Dial을 허가한다. remote(#staff)는 이 서비스에 닿지 못한다.
# 핵심: ZTNA 정책은 서비스마다, 신원 속성마다 따로 준다. 한 서비스를 열어도 다른 서비스는 닫혀 있다.
#   bash instructor/ch07/files-ssh.sh up      # 서비스·관리자 신원·정책 생성 + 비교
#   bash instructor/ch07/files-ssh.sh down
. "$(dirname "$0")/../../labs/ch07/lib.sh"
ZPW=lab-only-ziti-2027
login="ziti edge login ziti.netsec.test:1280 -u admin -p $ZPW -y >/dev/null"
case "${1:-up}" in
up)
  run ziti "$login
    ziti edge delete service files-ssh >/dev/null 2>&1; ziti edge delete config files-ssh.v1 >/dev/null 2>&1
    ziti edge delete service-policy files-ssh-dial >/dev/null 2>&1
    ziti edge create config files-ssh.v1 host.v1 '{\"protocol\":\"tcp\",\"address\":\"10.20.30.20\",\"port\":22}' >/dev/null
    ziti edge create service files-ssh --configs files-ssh.v1 >/dev/null
    ziti edge delete identity admin1 >/dev/null 2>&1; ziti edge create identity admin1 -a admins -o /tmp/admin1.jwt >/dev/null && cat /tmp/admin1.jwt
    # TODO: files-ssh 를 Dial 할 수 있는 정책을 만든다. 누구에게 허가해야 하나?
    # ziti edge create service-policy files-ssh-dial Dial --service-roles '@files-ssh' --identity-roles '#____' >/dev/null
    ziti edge create service-policy files-ssh-bind Bind --service-roles '@files-ssh' --identity-roles '#files-hosts' >/dev/null
    true" | put remote /tmp/admin1.jwt
  run remote "ziti edge enroll /tmp/admin1.jwt -o /tmp/admin1.json >/dev/null 2>&1 && rm -f /tmp/admin1.jwt"
  run_bg remote "ziti tunnel proxy --identity /tmp/admin1.json files-ssh:12222 > /tmp/admin-tunnel.log 2>&1"
  run_bg remote "ziti tunnel proxy --identity /tmp/remote.json files-ssh:12223 > /tmp/staff-ssh.log 2>&1"
  sleep 4
  echo -n "[비교] 관리자(#admins) -> files-ssh: "; run remote "nc -z -w3 127.0.0.1 12222 && echo 닿음 || echo 막힘"
  echo -n "[비교] remote(#staff)  -> files-ssh: "; run remote "timeout 5 ssh -o StrictHostKeyChecking=no -o ConnectTimeout=3 -p 12223 x@127.0.0.1 2>&1 | grep -qiE 'refused|timed out|closed' && echo 막힘 || echo 닿음" ;;
down)
  run remote "pkill -f 'files-ssh:1222' 2>/dev/null; true"
  run ziti "$login; ziti edge delete service-policy files-ssh-dial >/dev/null 2>&1; ziti edge delete service-policy files-ssh-bind >/dev/null 2>&1; ziti edge delete service files-ssh >/dev/null 2>&1; ziti edge delete identity admin1 >/dev/null 2>&1; true"; echo "[ziti] files-ssh 정리" ;;
esac
