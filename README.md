# NetSec Lab · 네트워크 보안 교재 실습실

『네트워크 보안: 원리에서 산업 현장까지』(도서출판 홍릉) 15개 장 실습을 학생 PC에서 돌리는 환경이다.
Windows에서는 실습 전용 WSL 배포판(`netsec-lab`)을 따로 만들어 그 안에서만 실습하므로,
다른 WSL 배포판, Docker Desktop, 네트워크 설정은 바뀌지 않는다.

> 설치 파일은 [Releases](https://github.com/homyungkim/netsec-lab/releases)의 맨 위 판에서 받는다.

## 폴더

| 경로 | 내용 |
|---|---|
| `lab/` | 학생 배포본 실습실(compose, 장별 실습, 확인 스크립트, `images.lock`) |
| `wsl-dist/rootfs/` | WSL 배포판 rootfs 빌드 파일(Docker Engine 29.9.3, Compose 5.7.1, kind, kubectl, cilium CLI, `netsec` 명령) |
| `wsl-dist/windows/` | Windows 설치·제거 스크립트와 Inno Setup 스크립트 |
| `wsl-dist/tools/` | 학생 배포본 생성, rootfs 빌드, 오프라인 묶음 빌드 |
| `.github/workflows/release.yml` | 이미지 빌드와 ghcr.io 업로드, rootfs·묶음 빌드, Release 게시 |

실습편 부록 A(확장 과제 풀이)가 쓰는 스크립트와 규칙 파일은 `lab/labs/chNN/ext/`에 있다.
교수자용 모범 답안(`instructor/`)은 이 저장소에 넣지 않는다.

## 사용 (학생)

1. `NetSecLab-Setup-2027.1.exe`를 실행한다. 오프라인 패키지를 받았다면 압축을 푼 폴더에서 실행한다.
2. 시작 메뉴 > NetSec Lab > **NetSec Lab 터미널**을 연다.
3. `netsec start` → `netsec check` → `netsec lab ch03` → `netsec check ch03`

설치 파일이 원본인지 확인하려면 PowerShell에서 `Get-FileHash NetSecLab-Setup-2027.1.exe`를 실행해
Release 페이지의 SHA-256 값과 비교한다. 1.0은 코드 서명을 하지 않으므로 Windows SmartScreen 경고가 나오면
"추가 정보" → "실행"을 누른다.

## 요구 사양

Windows 10 22H2 이상 또는 Windows 11(x64), CPU 가상화 켜짐, RAM 8GB 이상(권장 16GB), 빈 디스크 25GB.

## 안전 수칙

실습 도구에는 공격 기능이 있다. 실습실 망은 호스트 IP와 NAT가 없는 bridge 망이고 포트도 열지 않는다.
실습실 망 설정(경로, 이웃 테이블)을 바꿔 바깥으로 나가려 하지 않는다.

## 제3자 소프트웨어

이미지에는 Suricata(GPL-2.0), Zeek(BSD), Open5GS(AGPL-3.0), UERANSIM(GPL-3.0), MongoDB(SSPL),
OpenZiti(Apache-2.0), Cilium(Apache-2.0), ROS 2(Apache-2.0) 등이 수정 없이 들어 있다.
각 소프트웨어의 라이선스와 소스는 해당 프로젝트 저장소를 따른다.
