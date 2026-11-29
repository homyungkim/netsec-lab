#!/bin/sh
# 빌드 환경 전용 설정. 프록시 CA가 있을 때만 쓰고, cleanup에서 모두 지운다.
set -e
CA=/run/secrets/proxyca
case "$1" in
setup)
  if [ -s "$CA" ]; then
    mkdir -p /usr/local/share/ca-certificates /etc/ssl/certs
    cp "$CA" /usr/local/share/ca-certificates/zz-build-proxy.crt
    cat "$CA" >> /etc/ssl/certs/ca-certificates.crt
    cp /etc/apt/sources.list.d/ubuntu.sources /tmp/ubuntu.sources.orig
    sed -i 's#http://#https://#g; s#https://security.ubuntu.com#https://archive.ubuntu.com#' /etc/apt/sources.list.d/ubuntu.sources
    printf 'Acquire::https::CaInfo "/etc/ssl/certs/ca-certificates.crt";\n' > /etc/apt/apt.conf.d/99build-ca
  fi ;;
cleanup)
  if [ -f /usr/local/share/ca-certificates/zz-build-proxy.crt ]; then
    rm -f /usr/local/share/ca-certificates/zz-build-proxy.crt /etc/apt/apt.conf.d/99build-ca
    update-ca-certificates --fresh >/dev/null
    [ -f /tmp/ubuntu.sources.orig ] && mv /tmp/ubuntu.sources.orig /etc/apt/sources.list.d/ubuntu.sources
  fi ;;
esac
