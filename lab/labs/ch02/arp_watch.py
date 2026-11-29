#!/usr/bin/env python3
"""실습 2-2: ARP 패킷을 지켜보다가 IP와 MAC의 짝이 바뀌면 경보를 낸다.

라우터 컨테이너에서 내부망 인터페이스(int0)를 본다.
    docker compose exec router python3 /lab/labs/ch02/arp_watch.py --seconds 60

ARP 요청과 응답 모두에서 "보낸 쪽 IP = 보낸 쪽 MAC" 짝을 배운다.
처음 본 짝은 [학습]으로 적고, 이미 배운 IP가 다른 MAC으로 나타나면 [경보]를 낸다.
"""
import argparse, json, os, time
from scapy.all import ARP, sniff

p = argparse.ArgumentParser()
p.add_argument("--iface", default="int0")
p.add_argument("--seconds", type=int, default=60)
p.add_argument("--out", default="/captures/ch02/arp-alerts.jsonl")
a = p.parse_args()

os.makedirs(os.path.dirname(a.out), exist_ok=True)
log = open(a.out, "a")
seen = {}

def check(pkt):
    if ARP not in pkt or pkt[ARP].psrc == "0.0.0.0":
        return
    ip, mac = pkt[ARP].psrc, pkt[ARP].hwsrc
    kind = "응답" if pkt[ARP].op == 2 else "요청"
    old = seen.get(ip)
    if old is None:
        print(f"[학습] {time.strftime('%H:%M:%S')} {ip} = {mac} (ARP {kind})", flush=True)
    elif old != mac:
        alert = {"time": time.strftime("%H:%M:%S"), "ip": ip, "was": old, "now": mac, "op": kind}
        print("[경보] ARP 변조 의심:", json.dumps(alert, ensure_ascii=False), flush=True)
        log.write(json.dumps(alert, ensure_ascii=False) + "\n"); log.flush()
    seen[ip] = mac

print(f"[arp_watch] {a.iface} 감시 시작 ({a.seconds}초)", flush=True)
sniff(iface=a.iface, filter="arp", prn=check, store=False, timeout=a.seconds)
print(f"[arp_watch] 끝. 경보는 {a.out} 에 있다.", flush=True)
