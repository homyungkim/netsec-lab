# 실습 13 심화 (초안·미검증): ArduPilot Copter SITL
# 빌드에 20~40분, 디스크 약 6GB가 든다. 저사양 노트북은 labs/ch13/drone.py(모의 드론)로 대신한다.
FROM ubuntu:24.04
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates sudo lsb-release tzdata python3-pip \
 && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash pilot && echo 'pilot ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/pilot
USER pilot
WORKDIR /home/pilot
RUN git clone --depth 1 --branch Copter-4.6.3 --recurse-submodules --shallow-submodules https://github.com/ArduPilot/ardupilot.git
WORKDIR /home/pilot/ardupilot
RUN USER=pilot Tools/environment_install/install-prereqs-ubuntu.sh -y
RUN ./waf configure --board sitl && ./waf copter
# MAVLink를 UDP 14550으로 내보낸다. 서명은 MAVProxy에서 'signing setup <키>'로 켠다.
CMD ["bash", "-lc", "Tools/autotest/sim_vehicle.py -v ArduCopter --no-rebuild --no-mavproxy -A '--serial0=udpclient:10.50.0.10:14550'"]
