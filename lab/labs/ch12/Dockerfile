# 실습 12 이미지: 공통 이미지에 DICOM 통신 라이브러리(pynetdicom)를 더한다. GOOSE 부분은 표준 라이브러리만 쓴다.
FROM netsec-lab/labtools:2027.1
RUN python3 -m venv /opt/med && /opt/med/bin/pip install --no-cache-dir pydicom==2.4.5 pynetdicom==2.1.1
ENV PATH=/opt/med/bin:$PATH
