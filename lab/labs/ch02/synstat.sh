#!/usr/bin/env bash
# 실습 2: DMZ 웹 서버(web)의 반쯤 열린 연결 수와 SYN 쿠키 카운터를 본다.
#   bash labs/ch02/synstat.sh
cd "$(dirname "$0")/../.."
docker compose exec -T web sh -c '
  q=$(awk "\$4==\"03\"" /proc/net/tcp | wc -l)
  awk -v q="$q" "/^TcpExt:/{ if(!h){split(\$0,k);h=1} else {split(\$0,v);
      for(i in k){ if(k[i]==\"SyncookiesSent\") s=v[i]; if(k[i]==\"SyncookiesRecv\") r=v[i] } } }
      END{ printf \"[web] SYN_RECV %d개 / SYN 쿠키 보냄 %d / SYN 쿠키로 맺은 연결 %d\n\", q, s, r }" /proc/net/netstat'
