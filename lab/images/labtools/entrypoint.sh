#!/bin/sh
# 모든 실습 호스트의 공통 시작 스크립트
#   LAB_GW        : 기본 경로로 쓸 경계 라우터 주소 (라우터 자신은 비워 둔다)
#   LAB_PASSWORD  : student 계정 비밀번호 (실습실 내부 전용)
set -e

if [ -n "$LAB_GW" ]; then
    # Docker가 넣은 기본 경로를 지우고 경계 라우터를 거치게 한다.
    # 그래야 모든 망 간 트래픽이 라우터와 관측 센서를 지난다.
    ip route replace default via "$LAB_GW"
fi

if [ -n "$LAB_PASSWORD" ]; then
    echo "student:$LAB_PASSWORD" | chpasswd
fi

exec "$@"
