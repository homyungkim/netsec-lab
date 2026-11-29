# 실습 13 이미지: 공통 이미지에 ADS-B 디코더(pyModeS 3.x)와 MAVLink 라이브러리(pymavlink)를 더한다.
FROM netsec-lab/labtools:2027.1
RUN python3 -m venv /opt/uav && /opt/uav/bin/pip install --no-cache-dir pyModeS==3.7.0 pymavlink==2.4.50
ENV PATH=/opt/uav/bin:$PATH
