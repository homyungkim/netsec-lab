# 실습 10 분석 이미지: 공통 이미지에 머신러닝 라이브러리만 더한다.
FROM netsec-lab/labtools:2027.1
RUN python3 -m venv /opt/ml && /opt/ml/bin/pip install --no-cache-dir \
      scikit-learn==1.7.2 pandas==2.3.3
ENV PATH=/opt/ml/bin:$PATH
