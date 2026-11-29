#!/usr/bin/env bash
# 실습 11-2 확인 (SROS2): 보안 적용 전에는 명령 문자열이 패킷에 그대로, 적용 후에는 암호화
# 키 저장소가 없는 intruder 노드는 보안 적용 전에는 엿듣고 주입할 수 있지만, 적용 후에는 둘 다 못 한다.
cd "$(dirname "$0")/../.." && . checks/lib.sh
C="-f compose.yaml -f labs/ch11/compose.yaml -f labs/ch11/ros.yaml"
d() { docker compose $C exec -T "$@"; }
docker compose $C up -d >/dev/null 2>&1; sleep 4
d ctrl bash /lab/labs/ch11/ros_demo.sh keys
for mode in plain secure; do
  ( d robot-net sh -c "timeout 20 tcpdump -U -ni eth0 -w /captures/ch11/dds-$mode.pcap udp" >/dev/null 2>&1 & )
  sleep 1
  ( d ctrl bash /lab/labs/ch11/ros_demo.sh pub $mode & )
  got=$(d robot bash /lab/labs/ch11/ros_demo.sh echo $mode)
  sleep 4
  [ -n "$got" ] && ok "[$mode] 로봇이 명령을 받음" || ng "[$mode] 명령 수신 실패"
done
# 침입 노드 (키 없음)
( d ctrl bash /lab/labs/ch11/ros_demo.sh pub plain & ); sleep 1
d intruder bash /lab/labs/ch11/ros_demo.sh echo plain | grep -q CMD_42 && ok "[plain] 침입 노드가 명령을 엿들음" || ng "[plain] 침입 노드 엿듣기 실패"
sleep 18
( d intruder bash /lab/labs/ch11/ros_demo.sh inject plain >/dev/null 2>&1 & ); sleep 1
d robot bash /lab/labs/ch11/ros_demo.sh echo plain | grep -q CMD_99 && ok "[plain] 침입 노드의 위조 명령이 로봇에 들어감" || ng "[plain] 위조 명령 주입 실패"
sleep 14
( d ctrl bash /lab/labs/ch11/ros_demo.sh pub secure & ); sleep 1
d intruder bash /lab/labs/ch11/ros_demo.sh echo plain | grep -q CMD_42 && ng "[secure] 침입 노드가 여전히 엿들음" || ok "[secure] 침입 노드는 명령을 받지 못함"
sleep 18
( d intruder bash /lab/labs/ch11/ros_demo.sh inject plain >/dev/null 2>&1 & ); sleep 1
d robot bash /lab/labs/ch11/ros_demo.sh echo secure | grep -q CMD_99 && ng "[secure] 위조 명령이 로봇에 들어감" || ok "[secure] 침입 노드의 위조 명령은 로봇에 닿지 않음"
d robot-net sh -c 'grep -c ARM_JOINT_CMD_42 /captures/ch11/dds-plain.pcap' | grep -qv '^0' && ok "보안 전: 명령 문자열이 패킷에 평문으로 보임" || ng "평문 확인 실패"
d robot-net sh -c 'grep -c ARM_JOINT_CMD_42 /captures/ch11/dds-secure.pcap' | grep -q '^0' && ok "SROS2 적용 후: 패킷에서 명령 문자열이 사라짐" || ng "보안 적용 후에도 평문이 보임"
n=$(d robot-net tshark -r /captures/ch11/dds-secure.pcap -Y 'rtps.sm.id == 0x31' 2>/dev/null | wc -l)
[ "${n:-0}" -gt 0 ] && ok "RTPS SEC_PREFIX 보안 서브메시지 ${n}개 확인" || ng "SEC_PREFIX 없음"
summary
