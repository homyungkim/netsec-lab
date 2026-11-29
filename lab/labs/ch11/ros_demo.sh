#!/bin/bash
# 실습 11-2: 제어기(ctrl)가 로봇(robot)에게 관절 명령을 보낸다. 보안 적용 여부를 인자로 받는다.
#   ros_demo.sh pub plain|secure      (ctrl 에서)
#   ros_demo.sh echo plain|secure     (robot 에서)
#   ros_demo.sh keys                  (한 번만: 키 저장소와 enclave 생성)
#   ros_demo.sh inject plain|secure   (intruder 에서: 위조 관절 명령 주입)
source /opt/ros/jazzy/setup.bash
mode=$2
if [ "$mode" = secure ]; then
  export ROS_SECURITY_KEYSTORE=/keys/keystore
  export ROS_SECURITY_ENABLE=true
  export ROS_SECURITY_STRATEGY=Enforce
  export ROS_SECURITY_ENCLAVE_OVERRIDE=/lab/arm
fi
case "$1" in
  keys) rm -rf /keys/keystore
        ros2 security create_keystore /keys/keystore >/dev/null
        ros2 security create_enclave /keys/keystore /lab/arm >/dev/null
        echo "[sros2] 키 저장소 /keys/keystore, enclave /lab/arm 생성" ;;
  pub)  timeout 20 ros2 topic pub -r 2 /arm/cmd std_msgs/msg/String "{data: 'ARM_JOINT_CMD_42'}" >/dev/null 2>&1 ;;
  inject) timeout 15 ros2 topic pub -r 2 /arm/cmd std_msgs/msg/String "{data: 'ARM_JOINT_CMD_99'}" 2>&1 | grep -v '^publish' | head -3 ;;
  echo) timeout 18 ros2 topic echo /arm/cmd std_msgs/msg/String 2>/dev/null | grep -m3 ARM_JOINT ;;
esac
