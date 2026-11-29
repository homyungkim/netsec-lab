#!/bin/sh
# 실습 9: Zeek 로그 여러 개를 시간순 한 줄 요약으로 합친다. 학생이 이 출력을 보고 단계를 나눈다.
# zeek 컨테이너 안에서:  cd /captures/ch09/zeek && sh /lab-ch09/timeline.sh
fmt='%Y-%m-%dT%H:%M:%S'
{
  # 응답 없는(S0)·거부된(REJ) 접속은 출발지·목적지별로 묶어 "스캔" 한 줄로 요약한다.
  zeek-cut -d -D "$fmt" ts id.orig_h id.resp_h id.resp_p conn_state < conn.log | awk '
    $5=="S0"||$5=="REJ" { k=$2" -> "$3; if (!(k in first)) first[k]=$1; n[k]++ }
    END { for (k in n) if (n[k]>=10) print first[k], "scan ", k, "포트", n[k] "개" }'
  zeek-cut -d -D "$fmt" ts id.orig_h query qtype_name < dns.log | awk '{print $1, "dns  ", $2, $3, $4}'
  zeek-cut -d -D "$fmt" ts id.orig_h id.resp_h method host uri status_code < http.log | awk '{print $1, "http ", $2" -> "$3, $4, $5$6, $7}'
  [ -f ssh.log ] && zeek-cut -d -D "$fmt" ts id.orig_h id.resp_h auth_attempts auth_success < ssh.log | awk '{print $1, "ssh  ", $2" -> "$3, "시도", $4, "성공", $5}'
} | sort
