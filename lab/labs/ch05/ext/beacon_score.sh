#!/bin/sh
log=${1:-conn.log}
zeek-cut ts id.orig_h id.resp_h id.resp_p orig_bytes resp_bytes < "$log" | sort -k2,4 -k1n | awk '
  { key=$2" -> "$3":"$4; b=$5+$6
    c[key]++; bs[key]+=b; bss[key]+=b*b
    if (key==prev) { d=$1-last; if (!(key in mn) || d<mn[key]) mn[key]=d; if (d>mx[key]) mx[key]=d }
    prev=key; last=$1 }
  END { for (k in c) if (c[k]>=4) { m=bs[k]/c[k]; v=bss[k]/c[k]-m*m; if(v<0)v=0
          printf "%-34s 횟수 %3d  간격범위 %5.2f초  바이트평균 %6.0f  바이트CV %.3f\n", k, c[k], mx[k]-mn[k], m, (m>0?sqrt(v)/m:0) } }'
