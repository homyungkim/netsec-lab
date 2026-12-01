# netsec-lab WSL 배포판 rootfs
# 이 이미지를 만든 뒤 `docker export`로 tar를 뽑아 Windows에서 `wsl --import`로 가져온다.
# 버전은 노트북(Docker Desktop 29.9.3, Compose 5.7.1)에서 15개 장을 검증한 값과 맞췄다.
#
# 빌드: tools/build-rootfs.sh  (프록시가 필요한 빌드 환경이면 PROXY_CA, HTTPS_PROXY 인자를 넘긴다.
#        이 값들은 마지막 단계에서 지워 배포판에 남지 않는다.)

ARG BASE=ubuntu:26.04
FROM ${BASE}

ARG DOCKER_VERSION=5:29.9.3-1~ubuntu.26.04~resolute
ARG COMPOSE_VERSION=5.7.1-1~ubuntu.26.04~resolute
ARG KIND_VERSION=v0.30.0
ARG KUBECTL_VERSION=v1.34.0
ARG CILIUM_CLI_VERSION=v0.18.9
ARG LAB_RELEASE=2027.1
ARG HTTPS_PROXY=
ARG PROXY_CA=

ENV DEBIAN_FRONTEND=noninteractive

COPY build-env.sh /tmp/build-env.sh
RUN --mount=type=secret,id=proxyca,required=false \
    sh /tmp/build-env.sh setup \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      systemd systemd-sysv dbus ca-certificates curl gnupg sudo less nano jq \
      iproute2 iptables nftables kmod procps zstd bash-completion locales tzdata \
      libpam-systemd dbus-user-session \
      python3 python3-cryptography \
 && install -m 0755 -d /etc/apt/keyrings \
 && curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc \
 && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu resolute stable" \
      > /etc/apt/sources.list.d/docker.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      docker-ce=${DOCKER_VERSION} docker-ce-cli=${DOCKER_VERSION} containerd.io \
      docker-compose-plugin=${COMPOSE_VERSION} docker-buildx-plugin \
 && apt-mark hold docker-ce docker-ce-cli docker-compose-plugin \
 && curl -fsSLo /usr/local/bin/kind https://github.com/kubernetes-sigs/kind/releases/download/${KIND_VERSION}/kind-linux-amd64 \
 && curl -fsSLo /usr/local/bin/kubectl https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl \
 && curl -fsSL https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VERSION}/cilium-linux-amd64.tar.gz \
      | tar -xz -C /usr/local/bin cilium \
 && chmod 0755 /usr/local/bin/kind /usr/local/bin/kubectl /usr/local/bin/cilium \
 && locale-gen ko_KR.UTF-8 en_US.UTF-8 \
 && ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime \
 && (userdel -r ubuntu 2>/dev/null || true) \
 && useradd -m -u 1000 -s /bin/bash -G docker,sudo student \
 && echo 'student ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/student \
 && chmod 0440 /etc/sudoers.d/student \
 && apt-get clean && rm -rf /var/lib/apt/lists/* \
 && sh /tmp/build-env.sh cleanup && rm -f /tmp/build-env.sh

COPY wsl.conf /etc/wsl.conf
COPY daemon.json /etc/docker/daemon.json
COPY netsec /usr/local/bin/netsec
COPY netsec-firstboot.sh /opt/netsec/firstboot.sh
COPY motd.txt /etc/motd
COPY lab/ /opt/netsec/lab/
RUN chmod 0755 /usr/local/bin/netsec /opt/netsec/firstboot.sh \
 && echo "${LAB_RELEASE}" > /opt/netsec/RELEASE \
 && mkdir -p /opt/netsec/images \
 && systemctl enable docker.service containerd.service \
 && echo 'export LANG=ko_KR.UTF-8' >> /home/student/.bashrc \
 && echo '[ -f /etc/motd ] && [ -z "$NETSEC_QUIET" ] && cat /etc/motd' >> /home/student/.bashrc \
 && echo 'cd ~/netsec-lab 2>/dev/null || true' >> /home/student/.bashrc \
 && echo 'source <(netsec completion 2>/dev/null) 2>/dev/null || true' >> /home/student/.bashrc
