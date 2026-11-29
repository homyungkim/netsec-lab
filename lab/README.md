# 네트워크 보안 교재 공통 실습실

노트북 한 대에서 외부망·DMZ·내부망, 경계 라우터, 관측 센서(Suricata·Zeek)를 띄우는 실습 환경이다.
교재 13개 장의 실습이 모두 이 실습실 위에서 돈다.

## 필요한 것
- Windows: WSL2 기반 Docker Desktop / macOS: Docker Desktop / Linux: Docker Engine 28.1 이상
- RAM 8GB(Docker에 4GB 할당), 빈 디스크 20GB, Wireshark
- 확인 스크립트(`*.sh`)는 macOS·Linux 터미널, WSL2, Git Bash 중 하나에서 실행한다.

## 시작
```bash
docker compose up -d --build       # 처음에는 이미지 빌드로 5~10분
bash checks/base.sh                # 29개 항목 점검
```

## 장별 실습
```bash
docker compose -f compose.yaml -f labs/ch03/compose.yaml up -d
bash labs/ch03/check.sh
```
추가 구성이 없는 장(1·9·15장)은 기본 실습실만 쓴다. 장을 바꿀 때는 `bash scripts/lab.sh reset`.

## 폴더
| 경로 | 내용 |
|---|---|
| `compose.yaml` | 기본 실습실 |
| `images/labtools/` | 모든 실습 호스트가 쓰는 공통 이미지 |
| `config/` | 라우터 방화벽, 센서 규칙, DMZ·내부 서비스 설정 |
| `checks/` | 기본 점검과 공용 함수 |
| `labs/chNN/` | 장별 추가 구성, 실습 스크립트, 확인 스크립트 |
| `instructor/` | 모범 답안 (학생 배포본에서는 뺀다) |
| `captures/` | 실습 결과 PCAP·로그 (Git에 넣지 않는다) |

## 안전 원칙
- 실습실의 모든 망은 호스트 쪽 IP와 NAT가 없는 브리지다. 경계 라우터에는 기본 경로가 없고,
  실습실 대역 밖으로 가는 패킷은 nftables가 한 번 더 버린다.
- 주소는 문서용 예약 대역(RFC 5737)과 `.test` 도메인(RFC 6761)만 쓴다.
- 무선·항공 실습은 아무것도 송신하지 않는다.
- 실습실 망 설정(경로, 이웃 테이블)을 바꿔 바깥으로 나가려 하지 않는다.

## 검증 상태 (2026-11-27, Linux Docker Engine 29.9.3, Compose 5.7.1)
- 통과: 기본 점검, 1·2·3·4·5·9·10·11·13·15장 (`verify-2026-11-27.log`, 당시 번호로는 12·13장). 2026-11-27 15장 구성으로 바꾸며 labs/ch12→ch13, ch13→ch15로 옮기고 새 ch12(기반시설망)·ch14(이동체망)를 더함
- 13장(옛 12장)은 pyModeS 3.7.0으로 올린 뒤 다시 확인해 6/6 통과 (2026-11-27)
- 초안: 6장(SCTP 필요), 7장(Ziti 설정 스크립트 작성 예정), 8장(kind·Cilium)
