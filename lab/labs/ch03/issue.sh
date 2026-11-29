#!/bin/sh
# 실습 3: 사설 CA에서 ACME(http-01)로 www.hanbit.test 인증서를 받는다.
#   docker compose -f compose.yaml -f labs/ch03/compose.yaml exec acme-client sh /lab-ch03/issue.sh
# (acme-client 에는 /lab 이 없으므로 아래 check.sh 처럼 명령을 직접 넘겨도 된다)
certbot certonly --non-interactive --agree-tos -m admin@hanbit.test \
  --server https://ca.corp.hanbit.test:9000/acme/acme/directory \
  --webroot -w /var/www/acme -d www.hanbit.test
