# 실습 11 OT 이미지: 공통 이미지에 Modbus 라이브러리를 더한다.
FROM netsec-lab/labtools:2027.1
RUN python3 -m venv /opt/ot && /opt/ot/bin/pip install --no-cache-dir pymodbus==3.11.3 scapy==2.6.1
ENV PATH=/opt/ot/bin:$PATH
