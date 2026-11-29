#!/bin/sh
# 실습 15 봉쇄(본문 따라 하기의 규칙과 같다). C2 서버(203.0.113.20)로 나가는 모든 통신을 끊고 기록한다.
# 라우터 컨테이너 안에서:  sh /lab/labs/ch15/contain.sh
nft insert rule inet lab forward ip daddr 203.0.113.20 counter log group 1 prefix "LAB-CONTAIN-C2" drop
nft insert rule inet lab forward ip saddr 203.0.113.20 counter log group 1 prefix "LAB-CONTAIN-C2" drop
nft list chain inet lab forward | grep CONTAIN
