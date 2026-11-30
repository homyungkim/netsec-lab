# NetSec Lab 실습 안내서

「네트워크 보안: 원리에서 산업 현장까지」 실습실 설치와 사용 · 2027.1 버전

## 1. 이 안내서와 실습실

이 안내서는 교재의 실습실을 설치 파일로 설치하고 쓰는 방법을 설명한다. 수업에서 실습을 진행하는 교수자와 혼자 책으로 공부하는 독자를 함께 대상으로 한다. 1\~7절은 모두가 읽고, 8절은 교수자가 더 읽는다.

### 무엇이 설치되나

설치 파일은 Windows에 실습 전용 WSL2 배포판 netsec-lab을 하나 만든다. 실습은 모두 이 배포판 안에서 한다. 배포판에 들어가는 것은 다음과 같다.

**표 1 netsec-lab 배포판의 구성**

| 구성 요소 | 버전 | 쓰는 곳 |
|---|---|---|
| Ubuntu | 26.04 | 배포판의 기본 운영체제 |
| Docker Engine | 29.9.3 | 모든 장의 실습실 |
| Docker Compose | 5.7.1 | 모든 장의 실습실 |
| kind | v0.30.0 | 8장 Kubernetes 클러스터 |
| kubectl | v1.34.0 | 8장 |
| cilium CLI | v0.18.9 | 8장 |
| Python 3, cryptography | 배포판 기본 | 6장 suci.py·aka.py |
| netsec 명령 | 2027.1 | 실습실 켜기·장별 구성·확인 |
| 실습 이미지 | 20개, 약 10GB | 장별 노드 |
| 실습 폴더 | /home/student/netsec-lab | 책의 netsec-lab 폴더 |

설치 파일은 다음을 바꾸지 않는다. 다른 WSL 배포판, Docker Desktop, Windows 방화벽과 네트워크 설정, 사용자 폴더의 .wslconfig 파일이다. WSL이 처음부터 없는 PC에서만 WSL 기능을 켠다.

### 책 본문과의 관계

책 본문의 명령은 netsec-lab 터미널에서 그대로 실행된다. 본문 프롬프트 student@laptop:\~/netsec-lab\$와 터미널의 student@netsec-lab:\~/netsec-lab\$는 같은 폴더를 가리킨다. netsec 명령은 자주 쓰는 docker compose 명령을 줄여 쓴 것이다(4절 표 4). 본문의 Git Bash 안내(MSYS\_NO\_PATHCONV=1)는 이 배포판에서는 필요 없다.

### 실습 수칙

정보통신망법 제48조는 정당한 권한 없이 정보통신망에 침입하는 행위를 금지한다. 실습 도구에는 스캔과 위조 기능이 있다. 실습은 실습실 안에서만 하고, 실습실의 망 설정을 바꿔 실제 망으로 패킷을 내보내지 않는다. 설치 화면에서 이 수칙에 동의해야 설치가 진행된다.

## 2. 준비

**표 2 설치에 필요한 사양**

| 항목 | 최소 | 권장 |
|---|---|---|
| 운영체제 | Windows 10 22H2(빌드 19045) | Windows 11 |
| CPU | x64, 가상화(Intel VT-x 또는 AMD-V) 켜짐 | 4코어 이상 |
| 메모리 | 8GB | 16GB |
| 빈 디스크 | 25GB(C 드라이브) | 40GB |
| 인터넷 | 설치 때 약 10GB 받기 | 오프라인 묶음이 있으면 필요 없음 |
| 권한 | WSL이 없는 PC만 관리자 권한 한 번 | |
| 패킷 분석 | Windows용 Wireshark | Wireshark 4.6 |

Windows on ARM PC와 macOS는 2027.1 버전 설치 파일의 대상이 아니다. macOS와 Linux에서는 책 1장의 방법대로 Docker Desktop이나 Docker Engine(28.1 이상)에 실습 폴더를 직접 내려받아 쓴다.

Wireshark를 설치할 때 Npcap 설치는 체크하고, "Restrict Npcap driver's access to Administrators only"는 체크하지 않는다. 다른 구성 요소는 기본값으로 둔다.

CPU 가상화가 꺼져 있으면 설치가 멈춘다. 작업 관리자의 성능 탭에서 CPU를 누르면 "가상화: 사용"인지 확인할 수 있다. "사용 안 함"이면 BIOS/UEFI 설정에서 켠다.

## 3. 설치

### 3.1 설치 파일 받기

설치 파일은 교재 저장소의 Releases 페이지에 있다.

```
https://github.com/homyungkim/netsec-lab/releases
```

![](img/g01-releases.png)

**그림 1 Releases 페이지의 v2027.1**

Assets 목록에서 NetSecLab-Setup-2027.1.exe와 .sha256 파일을 받는다. 안내서 PDF와 오프라인 묶음(netsec-\*.tar.zst)도 같은 곳에 있다.

2027.1 버전에서 받을 파일은 다음 두 개다.

- NetSecLab-Setup-2027.1.exe: 설치 파일
- NetSecLab-Setup-2027.1.exe.sha256: 설치 파일의 SHA-256 값

받은 파일이 변조되지 않았는지 PowerShell에서 확인한다. 출력된 값이 .sha256 파일의 값과 같아야 한다.

```
PS> Get-FileHash .\NetSecLab-Setup-2027.1.exe -Algorithm SHA256
```

![](img/g02-hash.png)

**그림 2 PowerShell로 SHA-256 값 확인**

Hash 열의 값이 .sha256 파일의 첫 단어와 같으면 받은 파일이 올바르다.

### 3.2 설치 파일 실행

설치 파일을 더블클릭한다. 2027.1 버전은 코드 서명을 하지 않아 "Windows의 PC 보호" 창이 뜬다. 3.1의 SHA-256 값을 확인했다면 "추가 정보"를 누르고 "실행"을 누른다.

![](img/g04-welcome.png)

**그림 3 설치 시작 화면**

실습 전용 배포판을 따로 만든다는 점과 필요한 사양을 알려 준다.

![](img/g05-license.png)

**그림 4 실습 수칙 동의**

기본값은 "동의하지 않습니다"다. "동의합니다"를 골라야 다음 단계로 넘어간다.

![](img/g06-ready.png)

**그림 5 설치 준비 완료**

설치 위치는 사용자 폴더의 AppData\\Local\\NetSecLab으로 정해져 있다. 설치를 누르면 PowerShell 창이 열린다.

관리자 권한은 묻지 않는다. PowerShell 창에서는 다음 여섯 단계가 진행된다.

**표 3 설치 단계**

| 단계 | 하는 일 | 걸리는 시간 |
|---|---|---|
| 1/6 사전 점검 | Windows 빌드, x64, 가상화, 메모리, 빈 디스크 확인 | 몇 초 |
| 2/6 WSL2 준비 | WSL 확인. 2.1.5보다 낮으면 업데이트 | 0\~7분 |
| 3/6 배포판 가져오기 | netsec-lab 배포판 등록 | 1\~2분 |
| 4/6 실습 이미지 적재 | 오프라인 묶음이 있는지 확인하고 적재 방법 정하기 | 몇 초 |
| 5/6 초기 설정과 진단 | 실습 폴더 만들기, 오프라인 묶음 적재 또는 레지스트리에서 이미지 받기, netsec doctor | 5\~20분 |
| 6/6 바로가기 | 시작 메뉴 > NetSec Lab | 몇 초 |

![](img/g07-progress.png)

**그림 6 설치 단계가 진행되는 PowerShell 창**

단계마다 [n/6] 줄이 출력된다. 레지스트리에서 이미지를 받을 때는 5/6 아래에 이미지마다 "받기:" 줄이 출력되고, 이 단계가 가장 오래 걸린다.

2026년 11월 29일 Windows 11 노트북(메모리 16GB)에서 설치에 4\~20분이 걸렸다. 이미지를 받는 속도에 따라 달라진다. 2단계의 WSL 업데이트는 진행 표시 없이 몇 분 동안 멈춘 것처럼 보일 수 있다. 창을 닫지 않고 기다린다.

WSL이 없는 PC에서는 2단계에서 관리자 권한 창이 뜨고 WSL 기능을 켠다. "재부팅한 뒤 설치 프로그램을 다시 실행하세요"가 나오면 재부팅하고 설치 파일을 한 번 더 실행한다.

![](img/g08-finish.png)

**그림 7 설치 완료**

마침을 누르면 설치가 끝난다.

### 3.3 오프라인 묶음으로 설치하기

강의실처럼 여러 PC가 한꺼번에 설치하면 이미지 받기가 느려진다. 이때는 오프라인 묶음을 쓴다. 오프라인 묶음은 이미지 20개를 장 묶음별로 압축한 파일(\*.tar.zst)과 SHA-256 파일이다. 합계는 약 2.5GB다. 설치 파일 옆에 bundles 폴더를 두고 그 안에 묶음 파일을 넣은 뒤 설치 파일을 실행한다.

```
NetSecLab-Setup-2027.1.exe
bundles\
    core.tar.zst   core.tar.zst.sha256
    pki.tar.zst    ...
```

설치 프로그램은 4단계에서 bundles 폴더를 찾고, 폴더가 있으면 5단계에서 레지스트리 대신 묶음을 적재한다. 해시가 맞지 않는 묶음이 있으면 설치를 멈춘다.

### 3.4 설치 확인

시작 메뉴 > NetSec Lab > NetSec Lab 터미널을 연다.

![](img/g09-startmenu.png)

**그림 8 시작 메뉴의 NetSec Lab 폴더**

터미널, 실습 결과 폴더, 실습 안내서, 제거 바로 가기가 생긴다.

다음 세 명령으로 설치를 확인한다.

```
student@netsec-lab:~/netsec-lab$ netsec doctor
student@netsec-lab:~/netsec-lab$ netsec start
student@netsec-lab:~/netsec-lab$ netsec check
```

netsec doctor는 커널, cgroup, 메모리, 디스크, Docker Engine, 실습 이미지, veth·tc 미러링·nftables·SCTP 동작을 점검한다. netsec check는 기본 실습실 29개 항목을 점검한다.

![](img/g10-doctor.png)

**그림 9 netsec doctor 결과**

마지막 줄의 "문제" 개수가 0이면 실습을 시작할 수 있다.

![](img/g11-check.png)

**그림 10 netsec start와 netsec check 결과**

기본 실습실 29개 항목이 모두 [통과]로 나오고 "통과 29 / 실패 0"으로 끝난다.

## 4. 기본 사용

### 4.1 터미널과 실습 폴더

실습은 시작 메뉴의 NetSec Lab 터미널에서 한다. 터미널은 실습 폴더(\~/netsec-lab)에서 열린다. Windows 터미널이나 PowerShell에서 wsl -d netsec-lab을 실행해도 같다.

### 4.2 netsec 명령

**표 4 netsec 명령과 책 본문의 명령**

| netsec 명령 | 하는 일 | 책 본문의 같은 명령 |
|-------|--------|----------|
| netsec start | 기본 실습실 올리기 | docker compose up -d |
| netsec lab chNN | NN장 구성 올리기(다른 장 구성은 내림) | docker compose -f compose.yaml -f labs/chNN/compose.yaml up -d |
| netsec check | 기본 실습실 29개 항목 점검 | bash checks/base.sh |
| netsec check chNN | NN장 확인 스크립트 | bash labs/chNN/check.sh |
| netsec reset | 장별 구성과 결과 파일을 지우고 기본 상태로 | bash scripts/lab.sh reset |
| netsec stop | 실습실 내리기(결과 파일은 남음) | docker compose down |
| netsec shell 이름 | 컨테이너 셸 열기(기본 attacker) | docker compose exec 이름 bash |
| netsec status | 실행 중인 컨테이너 보기 | docker compose ps |
| netsec captures | 결과 폴더를 Windows 탐색기로 열기 | |
| netsec doctor | 환경 진단, 보고서를 captures에 저장 | |
| netsec load 폴더 | 오프라인 묶음 적재 | |
| netsec pull | 교재 레지스트리에서 이미지 받기 | |
| netsec selftest | 모든 장 확인 스크립트 실행(교수자용) | |
| netsec version | 버전 보기 | |

netsec 명령과 책 본문의 명령은 섞어 써도 된다. 장 번호는 ch3, ch03, 3 어느 형식으로 써도 된다.

실습 이미지는 설치 때 모두 들어온다. 본문의 docker compose up -d --build는 그대로 실행해도 새로 빌드하지 않는다. 10장 1단계의 docker build 줄은 건너뛴다. 실행하면 인터넷에서 패키지를 다시 받아 같은 이미지를 만든다.

### 4.3 결과 파일과 Wireshark

캡처, 센서 로그, 확인 결과는 실습 폴더의 captures 아래 장별 폴더(captures/ch01 등)에 쌓인다. Windows에서는 세 가지 방법으로 연다.

- 시작 메뉴 > NetSec Lab > 실습 결과 폴더
- 터미널에서 netsec captures
- 탐색기 주소 창에 \\\\wsl.localhost\\netsec-lab\\home\\student\\netsec-lab\\captures

![](img/g13-captures.png)

**그림 11 실습 결과 폴더**

장별 폴더(captures/ch01 등)에 캡처와 로그가 쌓인다.

pcap 파일은 Windows의 Wireshark로 바로 연다. 배포판이 꺼져 있으면 폴더가 열리지 않으므로 먼저 NetSec Lab 터미널을 연다.

![](img/g18-ch01-folder.png)

**그림 12 1장 결과 폴더**

first.pcap의 유형이 Wireshark capture file로 표시된다. 더블클릭하면 Wireshark로 열린다.

![](img/g14-wireshark.png)

**그림 13 Wireshark로 연 첫 캡처**

1장 확인 스크립트가 만든 first.pcap이다. 위쪽 패킷 목록에서 4번 HTTP GET 요청을 고르면 아래 왼쪽에 상세, 오른쪽에 바이트가 표시된다. 13·14번은 DNS 질의와 응답이다.

### 4.4 TLS 복호화(4장)

4장의 hs.pcap은 TLS 1.3으로 암호화되어 있다. 같은 폴더의 keys.log를 Wireshark에 지정하면 복호화된다.

1. 터미널에서 netsec lab ch04와 netsec check ch04를 실행한다. captures/ch04에 hs.pcap과 keys.log가 생긴다.
2. Wireshark에서 편집 > 설정을 열고 Protocols > TLS를 고른다.
3. (Pre)-Master-Secret log filename 칸에 \\\\wsl.localhost\\netsec-lab\\home\\student\\netsec-lab\\captures\\ch04\\keys.log를 넣고 확인을 누른다.
4. hs.pcap을 열고 표시 필터에 http를 입력한다.

![](img/g20-tls-keylog.png)

**그림 14 TLS 설정에서 키 로그 파일 지정**

(Pre)-Master-Secret log filename 칸에 keys.log 경로를 넣는다. 이 설정은 Wireshark를 다시 열어도 유지된다.

![](img/g21-tls-decrypted.png)

**그림 15 keys.log로 복호화한 4장 캡처**

http 필터로 복호화된 HTTP 요청 두 개가 보인다. 패킷을 고르면 바이트 창 아래에 Decrypted TLS 탭이 생기고, 복호화된 GET 요청이 표시된다.

### 4.5 끝낼 때

실습이 끝나면 netsec stop으로 실습실을 내린다. 배포판이 쓰던 메모리를 돌려받으려면 PowerShell에서 wsl --terminate netsec-lab을 실행한다. 다음 실습 때 터미널을 열고 netsec start를 실행하면 이어서 쓸 수 있다.

## 5. 장별 실습 진행

### 5.1 한 장의 흐름

장마다 다음 순서로 진행한다.

1. netsec start로 기본 실습실을 올린다. 이미 올라가 있으면 건너뛴다.
2. netsec lab chNN으로 그 장의 구성을 올린다. 1·9·10·15장처럼 추가 구성 파일이 없는 장은 건너뛴다.
3. 책의 "따라 하기"를 단계대로 실행한다.
4. netsec check chNN으로 결과를 확인한다.
5. 보고서에 쓸 파일을 captures/chNN에서 다른 곳으로 복사한다.
6. netsec reset으로 기본 상태로 되돌린다.

![](img/g12-lab.png)

**그림 16 장 구성 올리기와 확인 스크립트(2장 예)**

netsec lab ch02로 2장 구성을 올리고, 따라 하기를 마친 뒤 netsec check ch02로 확인한다. 항목마다 [통과] 또는 [실패]가 출력된다.

확인 스크립트의 출력은 "통과 N / 실패 M"으로 끝난다. [실패] 줄에는 무엇이 기대와 달랐는지 괄호 안에 값이 나온다. 책의 각 실습 "막히는 곳"에서 그 증상을 찾는다.

![](img/g15-fail.png)

**그림 17 학생 파일이 없을 때의 확인 결과(5장 예)**

따라 하기의 규칙을 쓰지 않고 확인하면 [실패]와 함께 어느 단계를 하면 되는지 출력된다.

5·7·11·12장의 확인 스크립트는 학생이 따라 하기에서 쓴 규칙이나 코드로 판정한다. 그 단계를 건너뛰면 해당 항목이 [실패]로 나오고, 어느 단계를 하면 되는지 함께 출력한다.

### 5.2 장별 메모

**표 5 장별 실습과 유의 사항**

| 장 | 실습 | 시작 명령 | 유의 사항 |
|--|----------|---------|----------------|
| 1 | 보안 실습실 | netsec start | 첫 캡처 first.pcap을 Wireshark로 연다 |
| 2 | ARP 스푸핑·SYN 플러드 | netsec lab ch02 | |
| 3 | 사설 CA와 ACME | netsec lab ch03 | |
| 4 | TLS 1.3 복호화와 PQ 키 교환 | netsec lab ch04 | keys.log를 Wireshark에 지정한다(4.4) |
| 5 | Suricata·Zeek | netsec lab ch05 | 확인 스크립트는 3·4·7단계에서 쓴 labs/ch05/local.rules로 판정한다. 10장도 5장의 extsvc-tls를 쓴다 |
| 6 | Open5GS 5G 코어 | netsec lab ch06 | SCTP가 필요하다. netsec doctor의 SCTP 줄을 확인한다 |
| 7 | OpenZiti ZTNA | netsec lab ch07 | 7단계 전에 files-ssh.sh의 빈칸을 채운다 |
| 8 | kind·Cilium | netsec lab ch08 | 기본 실습실을 내리고 클러스터를 올린다. 메모리 여유 4GB, 처음 한 번은 Cilium 이미지를 인터넷에서 받는다. 끝나면 netsec reset |
| 9 | PCAP 침투 타임라인 | netsec start | 추가 구성이 없다 |
| 10 | 플로우 이상 탐지 | netsec start, 본문 1단계 | 1단계의 docker build는 건너뛴다. 결과가 실행마다 조금씩 다르다. 확인 스크립트의 모델 비교는 동봉한 기준 캡처로 판정한다 |
| 11 | Modbus·SROS2 | netsec lab ch11 | 확인 스크립트는 9단계의 captures/ch11/my.rules로 판정한다. 2부는 ROS 2 이미지를 쓴다 |
| 12 | GOOSE·DICOM·BACnet | netsec lab ch12 | 5·6단계에서 verify_tag.py와 goose_monitor.py의 빈칸을 채워야 확인 스크립트가 모두 통과한다 |
| 13 | ADS-B·MAVLink | netsec lab ch13 | |
| 14 | CAN·AIS | netsec lab ch14 | |
| 15 | 모의 침해 대응 훈련 | netsec start, 본문 따라 하기 | 앞 장의 구성을 함께 쓴다. 90분 |

예상 소요 시간은 각 실습의 "준비물"에 있다. 2026년 11월 29일 노트북에서 실습실이 쓴 메모리는 기본 1.0GB, 8장 2.0GB였다. Docker Desktop을 함께 켜 둔 상태에서는 2.5GB였다.

## 6. 막히는 곳

먼저 netsec doctor를 실행한다. 보고서가 captures/doctor-날짜.txt에 저장된다. 교수자나 교재 저장소에 질문할 때 이 파일을 함께 보낸다.

**표 6 자주 만나는 문제와 조치**

| 증상 | 원인 | 조치 |
|----------|--------|----------|
| 설치 1단계에서 "CPU 가상화가 꺼져 있습니다" | BIOS/UEFI의 가상화 설정 | VT-x 또는 AMD-V(SVM)를 켜고 다시 설치 |
| 설치 1단계에서 빈 공간 부족 | C 드라이브 25GB 미만 | 공간을 비우고 다시 설치 |
| "이미 'netsec-lab' 배포판이 있습니다" | 이전 설치가 남아 있음 | 7.2의 방법으로 제거한 뒤 설치 |
| 2단계에서 몇 분 동안 멈춤 | WSL 업데이트를 받는 중 | 창을 닫지 않고 기다린다 |
| "설치는 끝났지만 진단에서 문제가 나왔습니다" | doctor의 "문제" 항목 | 설치 기록과 doctor 보고서의 문제 줄을 본다 |
| 이미지 받기 실패 | 네트워크 끊김, 학교·회사 프록시 | netsec pull을 다시 실행하거나 오프라인 묶음을 netsec load로 적재 |
| "Docker Engine이 응답하지 않습니다" | 배포판의 Docker가 아직 뜨지 않음 | sudo systemctl start docker |
| 8장 클러스터가 뜨지 않음 | 메모리 부족 | 다른 프로그램을 닫고 netsec reset 뒤 다시 netsec lab ch08 |
| captures 아래에서 "Permission denied" | 컨테이너가 root로 만든 결과 폴더 | bash scripts/captures-dirs.sh 또는 netsec reset |
| 결과 폴더가 열리지 않음 | 배포판이 꺼져 있음 | NetSec Lab 터미널을 먼저 연다 |
| 숫자가 책과 다름 | 무작위 간격, 실행 환경 | 확인 스크립트는 크기 관계를 본다. 각 장 "막히는 곳"을 참고 |

Docker Desktop을 함께 써도 된다. netsec-lab 배포판의 Docker Engine은 Docker Desktop과 다른 엔진이고, 실습실 망도 서로 겹치지 않는다. 메모리가 8GB인 PC에서는 실습 중에 Docker Desktop을 끄는 편이 낫다.

설치 기록은 %TEMP% 폴더의 netsec-lab-install-날짜.log에 남는다.

## 7. 업데이트와 제거

### 7.1 업데이트

netsec version으로 지금 버전을 확인한다. 새 버전이 나오면 Releases 페이지에 올라온다. 2027.1 버전은 덮어쓰기 설치를 하지 않는다. 결과 파일을 백업하고, 제거한 뒤 새 설치 파일로 설치한다.

### 7.2 제거

시작 메뉴 > NetSec Lab > NetSec Lab 제거를 실행한다. Windows 설정 > 앱 > 설치된 앱의 "NetSec Lab 2027.1"을 제거해도 된다. 시작 메뉴로 제거하면 실습 결과를 바탕 화면의 netsec-captures-날짜 폴더로 백업할지 묻는다.

![](img/g17-uninstall.png)

**그림 18 시작 메뉴로 제거할 때의 백업 질문**

Y를 누르면 실습 결과를 바탕 화면에 백업한 뒤 제거한다.

제거하면 netsec-lab 배포판과 그 가상 디스크(약 15GB), 시작 메뉴 바로가기, 설치 폴더가 지워진다. 배포판 안의 파일은 되살릴 수 없으므로 필요한 결과는 먼저 복사한다. WSL 기능, 다른 배포판, Docker Desktop은 그대로 남는다.

## 8. 교수자 안내

### 8.1 수업 전 준비

설치는 첫 실습 주 전에 과제로 내는 편이 좋다. 설치에 5\~25분이 걸리고, WSL이 없는 PC는 재부팅이 한 번 필요하기 때문이다. 첫 시간에는 netsec doctor와 netsec check 결과 화면을 제출하게 하면 설치 문제를 미리 찾을 수 있다.

강의실에서 한꺼번에 설치할 때는 3.3의 오프라인 묶음을 학내 공유 폴더나 USB 메모리로 나눠 준다. 실습실 PC에 학생 계정 권한만 있다면, WSL 기능은 관리자가 미리 켜 두어야 한다(wsl --install --no-distribution).

이 실습실은 Docker Desktop을 쓰지 않는다. Docker Engine은 Apache 2.0 사용 허가로 배포되므로 학교 소유 PC에서도 Docker Desktop의 유료 사용 조건을 따질 필요가 없다.

### 8.2 실습실 점검

교수자 자료를 받아 실습 폴더의 instructor 폴더(\~/netsec-lab/instructor)에 풀어 둔다. 그다음 netsec selftest를 실행하면 기본 점검과 15개 장의 확인 스크립트를 차례로 실행한다. instructor 폴더가 있으면 5·11·12장은 학생 답안 대신 모범 답안으로 판정한다. 장마다 통과·실패 수와 걸린 시간이 한 줄씩 나오고, 결과는 captures/selftest-날짜.json과 장별 로그로 남는다. 배포판이 보는 메모리가 7GB 미만이면 8장을 건너뛴다. WSL은 기본으로 PC 메모리의 절반을 배포판에 준다. netsec selftest --all로 8장까지 강제로 실행할 수 있다.

![](img/g16-selftest.png)

**그림 19 netsec selftest 결과**

장마다 통과·실패 수와 걸린 시간이 한 줄씩 출력된다.

### 8.3 평가에 쓰기

확인 스크립트(netsec check chNN)는 학생이 실습을 끝까지 했는지 확인하는 용도로 쓴다. 제출물로는 확인 스크립트 출력과 captures/chNN 폴더를 받는다. 확인 스크립트는 정확한 숫자 대신 크기 관계와 존재 여부를 본다. 실행마다 숫자가 달라지는 10장은 모델 비교 항목을 동봉한 기준 캡처로 판정하고, 학생 캡처의 값은 [참고] 줄로 따로 출력한다. 학생 캡처와 기준 캡처의 차이를 설명하게 하는 문제로 쓸 수 있다.

### 8.4 교수자 자료

모범 답안(Suricata 규칙, 빈칸을 채운 코드, 7장 정책 스크립트, 9·10장 해설), 연습문제 풀이, 채점 기준은 설치 파일과 공개 저장소에 넣지 않았다. 교수자 자료(NetSecLab-Instructor-2027.1.zip)는 도서출판 홍릉의 교수자 자료실에서 받는다. 본문 따라 하기에서 그대로 실행하는 파일(3장 이름 정책, 8장 egress 정책, 15장 봉쇄 규칙)은 실습 폴더에 들어 있다.

## 부록. 실습실이 쓰는 주소

**표 7 실습실 주소**

| 망 | 주소 | 비고 |
|---|---|---|
| 외부망(ext) | 203.0.113.0/24 | 문서용 예약 대역(RFC 5737) |
| DMZ | 198.51.100.0/24 | 문서용 예약 대역 |
| 내부망(int) | 10.20.30.0/24 | 경계 라우터는 각 망의 .254 |
| Docker 기본 브리지 | 172.31.255.0/24 | 배포판 안에서만 쓴다 |
| 장별 추가 망 | 172.30.0.0/16 안에서 /24씩 | 배포판 안에서만 쓴다 |

이 주소들은 netsec-lab 배포판의 가상 망 안에만 있다. 학교망이나 집 공유기의 주소와 겹쳐도 Windows의 인터넷 연결에는 영향이 없다.
