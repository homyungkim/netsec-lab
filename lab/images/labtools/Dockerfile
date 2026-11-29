# 실습실 공통 이미지: 공격자·사용자 PC·서버·라우터가 모두 이 이미지를 쓴다.
# 한 이미지로 통일하면 학생 노트북에 내려받는 용량이 줄고, 장마다 도구 버전이 같아진다.
FROM ubuntu:26.04

ARG DEBIAN_FRONTEND=noninteractive

# tshark 설치 중 나오는 대화형 질문을 미리 답해 둔다.
RUN echo 'wireshark-common wireshark-common/install-setuid boolean false' | debconf-set-selections

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates iproute2 iputils-ping iputils-arping traceroute \
        nftables tcpdump tshark nmap hping3 netcat-openbsd socat \
        curl dnsutils openssl openssh-server openssh-client sshpass \
        dnsmasq python3 python3-scapy python3-aiosmtpd python3-pip python3-venv \
        python3-cryptography \
        less vim-tiny jq procps \
    && rm -rf /var/lib/apt/lists/*

# 실습용 일반 계정. 비밀번호는 compose의 LAB_PASSWORD로 컨테이너 시작 시 정한다.
RUN useradd -m -s /bin/bash student

COPY entrypoint.sh /usr/local/bin/lab-entrypoint
RUN chmod +x /usr/local/bin/lab-entrypoint

ENTRYPOINT ["/usr/local/bin/lab-entrypoint"]
CMD ["sleep", "infinity"]
