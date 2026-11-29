# 실습 7 전용 이미지: 공통 이미지(labtools)에 WireGuard 도구와 OpenZiti CLI를 더한다.
# 공통 이미지는 건드리지 않는다. remote·vpn-gw·ziti·ziti-host가 모두 이 이미지를 쓴다.
FROM openziti/ziti-cli:2.0.0 AS ziti
FROM netsec-lab/labtools:2027.1
RUN apt-get update && apt-get install -y --no-install-recommends wireguard-tools wireguard-go \
    && rm -rf /var/lib/apt/lists/*
# ziti 한 실행 파일에 컨트롤러·라우터(quickstart), 관리 CLI, 터널러(tunnel)가 모두 들어 있다.
COPY --from=ziti /usr/local/bin/ziti /usr/local/bin/ziti
