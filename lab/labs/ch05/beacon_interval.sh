#!/bin/sh
# 실습 5: Zeek conn.log에서 같은 목적지로 가는 접속 간격을 계산해 비콘을 찾는다.
# zeek 컨테이너 안에서:  sh /lab-ch05/beacon_interval.sh /captures/ch05/zeek/conn.log
log=${1:-/captures/ch05/zeek/conn.log}
zeek-cut ts id.orig_h id.resp_h id.resp_p < "$log" | sort -k2,3 -k1n | awk '
  { key=$2" -> "$3":"$4
    if (key==prev) { d=$1-last; n[key]++; s[key]+=d; ss[key]+=d*d }
    prev=key; last=$1 }
  END { for (k in n) if (n[k]>=4) { m=s[k]/n[k]; v=ss[k]/n[k]-m*m; if(v<0)v=0
          printf "%-40s 간격 %d회  평균 %.2f초  표준편차 %.2f초\n", k, n[k], m, sqrt(v) } }'
