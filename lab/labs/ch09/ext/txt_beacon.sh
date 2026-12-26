#!/bin/sh
log=${1:-dns.log}
zeek-cut ts id.orig_h query qtype_name < "$log" | awk '$4=="TXT"' | sort -k2,2 -k1n | awk '
  { n=index($3,"."); if (n==0) next
    first=substr($3,1,n-1); parent=substr($3,n+1); key=$2" "parent
    if (seen[key SUBSEP first]++ == 0) uniq[key]++
    if (key in last) { d=$1-last[key]; if (d>mx[key]) mx[key]=d }
    last[key]=$1; c[key]++ }
  END { for (k in c) { r=uniq[k]/c[k]
          v=(c[k]>=4 && r>=0.8 && mx[k]<=10) ? "의심" : "정상"
          printf "%s  %-40s TXT %d회  서로 다른 이름 %d  최대 간격 %.1f초\n", v, k, c[k], uniq[k], mx[k] } }'
