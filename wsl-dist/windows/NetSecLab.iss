; Inno Setup 6 스크립트: NetSecLab-Setup-<판>.exe
; 컴파일: ISCC.exe NetSecLab.iss  (같은 폴더에 netsec-lab-rootfs.tar, install.ps1, uninstall.ps1, NetSecLab-Guide-<판>.pdf)
; 보통은 GitHub Actions release 워크플로의 installer 작업이 만든다. 이 파일은 UTF-8(BOM)으로 저장한다(Inno Setup이 한글을 바르게 읽게).
; 이미지 묶음(약 5~6GB)은 설치 파일 안에 넣지 않는다. 오프라인 패키지는 Setup.exe 옆 bundles\ 폴더에 두고 함께 압축해 배포한다.
; bundles\ 가 없으면 설치 스크립트가 교재 레지스트리에서 받는다.
; 1.0은 코드 서명을 하지 않는다(2026-11-29 결정). SHA-256 값을 자료실에 함께 싣는다.
#define AppVer "2027.1"

[Setup]
AppId={{6E0C3F7A-2D7B-4C55-9A3E-5D1B2C0A2027}
AppName=NetSec Lab (네트워크 보안 실습실)
AppVersion={#AppVer}
AppPublisher=네트워크 보안: 원리에서 산업 현장까지
DefaultDirName={localappdata}\NetSecLab
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19045
OutputBaseFilename=NetSecLab-Setup-{#AppVer}
LicenseFile=실습수칙.txt
Compression=lzma2/normal
SolidCompression=yes
DiskSpanning=no
Uninstallable=yes
UninstallDisplayName=NetSec Lab {#AppVer}
WizardStyle=modern
; Inno Setup 6은 시작 페이지를 기본으로 끈다. 사양 안내(WelcomeLabel2)를 보이려고 켠다.
DisableWelcomePage=no

[Languages]
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"

[Files]
Source: "install.ps1";   DestDir: "{app}\setup"; Flags: ignoreversion
Source: "uninstall.ps1"; DestDir: "{app}";       Flags: ignoreversion
Source: "NetSecLab-Guide-{#AppVer}.pdf"; DestDir: "{app}"; Flags: ignoreversion
Source: "netsec-lab-rootfs.tar"; DestDir: "{app}\setup"; Flags: ignoreversion deleteafterinstall

[Run]
Filename: "powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\setup\install.ps1"" -Rootfs ""{app}\setup\netsec-lab-rootfs.tar"" -Bundles ""{src}\bundles"" -InstallDir ""{app}"""; \
  StatusMsg: "실습실을 설치하는 중입니다(4~20분)..."; Flags: waituntilterminated

[UninstallRun]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\uninstall.ps1"" -Yes"; Flags: waituntilterminated; RunOnceId: "netseclab-unreg"

[Messages]
korean.WelcomeLabel2=네트워크 보안 교재 실습실을 설치합니다.%n%n- 실습 전용 WSL 배포판(netsec-lab)을 따로 만들고 그 안에서만 실습합니다.%n- 다른 WSL 배포판, Docker Desktop, 네트워크 설정은 바꾸지 않습니다.%n- WSL이 없는 PC는 관리자 권한과 재부팅이 한 번 필요합니다.%n- 빈 디스크 25GB, 메모리 8GB 이상이 필요합니다.%n%n실습 도구에는 공격 기능이 있습니다. 실습실 망 설정을 바꿔 바깥으로 나가지 않는다는 수칙에 동의해야 설치할 수 있습니다.
