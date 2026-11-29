# netsec-lab 설치 스크립트 (Windows 10 22H2 이상, Windows 11)
# 설치 프로그램(NetSecLab.iss)이 호출한다. 단독으로도 실행할 수 있다.
#   powershell -ExecutionPolicy Bypass -File install.ps1 [-Bundles <폴더>] [-Rootfs <tar>]
# 하는 일: 사전 점검 → WSL2 준비 → netsec-lab 배포판 가져오기 → 이미지 적재 → 진단 → 바로가기
# 이 파일은 UTF-8(BOM)로 저장한다. Windows PowerShell 5.1이 한글을 바르게 읽게 하기 위해서다.
# 하지 않는 일: .wslconfig 수정, 다른 배포판·Docker Desktop 변경, 방화벽·네트워크 설정 변경
param(
  [string]$Rootfs  = "$PSScriptRoot\netsec-lab-rootfs.tar",
  [string]$Bundles = "$PSScriptRoot\bundles",
  [string]$Distro  = "netsec-lab",
  [string]$InstallDir = "$env:LOCALAPPDATA\NetSecLab",
  [switch]$SkipShortcuts
)
$ErrorActionPreference = 'Stop'
function Say($m, $c = "Gray") { Write-Host "  $m" -ForegroundColor $c }
function Fail($m, $code = 1) { Write-Host "[오류] $m" -ForegroundColor Red; exit $code }
$log = Join-Path $env:TEMP "netsec-lab-install-$(Get-Date -Format yyyyMMdd-HHmm).log"
Start-Transcript -Path $log -Append | Out-Null

Write-Host "`n[1/6] 사전 점검"
$os = Get-CimInstance Win32_OperatingSystem
if ([int]$os.BuildNumber -lt 19045) { Fail "Windows 10 22H2(빌드 19045) 이상이 필요합니다. 지금 빌드: $($os.BuildNumber)" }
Say "Windows 빌드 $($os.BuildNumber)"
if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { Fail "x64 PC만 지원합니다(Windows on ARM은 1.0 지원 대상이 아닙니다)." }
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$hv  = (Get-CimInstance Win32_ComputerSystem).HypervisorPresent
if (-not $hv -and -not $cpu.VirtualizationFirmwareEnabled) {
  Start-Process "https://learn.microsoft.com/windows/wsl/troubleshooting#error-0x80370102-the-virtual-machine-could-not-be-started-because-a-required-feature-is-not-installed"
  Fail "CPU 가상화가 꺼져 있습니다. BIOS/UEFI에서 Intel VT-x 또는 AMD-V(SVM)를 켠 뒤 다시 실행하세요." 3
}
$memGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
if ($memGB -lt 7.5) { Say "메모리 ${memGB}GB: 최소 8GB를 권장합니다. 설치는 계속하지만 8장 실습이 어려울 수 있습니다." "Yellow" } else { Say "메모리 ${memGB}GB" }
$drive = (Get-Item $env:LOCALAPPDATA).PSDrive.Name
$freeGB = [math]::Floor((Get-PSDrive $drive).Free / 1GB)
if ($freeGB -lt 25) { Fail "$drive 드라이브의 빈 공간이 ${freeGB}GB입니다. 25GB 이상이 필요합니다." 4 }
Say "빈 디스크 ${freeGB}GB"
if (-not (Test-Path $Rootfs)) { Fail "배포판 파일을 찾지 못했습니다: $Rootfs" }

Write-Host "`n[2/6] WSL2 준비"
$wslOk = $false
try { wsl.exe --status *> $null; $wslOk = ($LASTEXITCODE -eq 0) } catch { $wslOk = $false }
if (-not $wslOk) {
  Say "WSL을 설치합니다. 관리자 권한이 필요하고, 끝나면 재부팅해야 합니다."
  Start-Process wsl.exe -ArgumentList '--install','--no-distribution' -Verb RunAs -Wait
  Say "재부팅한 뒤 설치 프로그램을 다시 실행하세요."; Stop-Transcript | Out-Null; exit 10
}
# wsl --update는 새 버전이 있으면 수백 MB를 받고 관리자 설치를 시도해 몇 분씩 걸린다(2026-11-29 시험: 6분 반, 변화 없음).
# 그래서 WSL이 2.1.5보다 낮거나 --version이 없는 옛 inbox WSL일 때만 부른다.
$MinWsl = [version]'2.1.5'
$wslVer = $null
try {
  $vout = (wsl.exe --version 2>$null | Out-String) -replace "`0", ''
  if ($LASTEXITCODE -eq 0 -and $vout -match '(\d+\.\d+\.\d+(\.\d+)?)') { $wslVer = [version]$Matches[1] }
} catch { $wslVer = $null }
if ($null -eq $wslVer -or $wslVer -lt $MinWsl) {
  Say "WSL을 업데이트합니다(수 분 걸릴 수 있음). 지금 버전: $(if ($wslVer) { $wslVer } else { '확인 안 됨' })" "Yellow"
  wsl.exe --update *> $null
} else { Say "WSL $wslVer" }
wsl.exe --set-default-version 2 *> $null

Write-Host "`n[3/6] 배포판 가져오기"
$existing = (wsl.exe -l -q) -replace "`0", '' | Where-Object { $_.Trim() -eq $Distro }
if ($existing) {
  Fail "이미 '$Distro' 배포판이 있습니다. 다시 설치하려면 먼저 제거 프로그램을 실행하세요." 5
}
New-Item -ItemType Directory -Force -Path "$InstallDir\wsl" | Out-Null
wsl.exe --import $Distro "$InstallDir\wsl" $Rootfs --version 2
if ($LASTEXITCODE -ne 0) { Fail "wsl --import 실패(코드 $LASTEXITCODE)" }
wsl.exe --terminate $Distro *> $null   # wsl.conf(systemd)를 적용하려면 한 번 내렸다 올린다
Say "배포판 '$Distro' 등록: $InstallDir\wsl"

Write-Host "`n[4/6] 실습 이미지 적재 (5~15분)"
$wslBundles = ''
if (Test-Path "$Bundles\*.tar.zst") {
  $wslBundles = (wsl.exe -d $Distro -u root -- wslpath -a ($Bundles -replace '\\','/')).Trim()
  Say "오프라인 묶음: $Bundles"
} else { Say "오프라인 묶음이 없어 교재 레지스트리에서 받습니다." }

Write-Host "`n[5/6] 초기 설정과 진단"
wsl.exe -d $Distro -u root -- /opt/netsec/firstboot.sh $wslBundles
$rc = $LASTEXITCODE

Write-Host "`n[6/6] 바로가기"
if (-not $SkipShortcuts) {
  $menu = Join-Path ([Environment]::GetFolderPath('Programs')) 'NetSec Lab'
  New-Item -ItemType Directory -Force -Path $menu | Out-Null
  $sh = New-Object -ComObject WScript.Shell
  $l = $sh.CreateShortcut("$menu\NetSec Lab 터미널.lnk"); $l.TargetPath = "$env:WINDIR\System32\wsl.exe"; $l.Arguments = "-d $Distro --cd ~"; $l.Save()
  $l = $sh.CreateShortcut("$menu\실습 결과 폴더.lnk"); $l.TargetPath = "\\wsl.localhost\$Distro\home\student\netsec-lab\captures"; $l.Save()
  $g = Get-ChildItem "$InstallDir\NetSecLab-Guide-*.pdf" -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) { $l = $sh.CreateShortcut("$menu\실습 안내서.lnk"); $l.TargetPath = $g.FullName; $l.Save() }
  $l = $sh.CreateShortcut("$menu\NetSec Lab 제거.lnk"); $l.TargetPath = "powershell.exe"; $l.Arguments = "-ExecutionPolicy Bypass -File `"$InstallDir\uninstall.ps1`""; $l.Save()
  $u = Join-Path $PSScriptRoot "uninstall.ps1"; if (-not (Test-Path "$InstallDir\uninstall.ps1")) { Copy-Item $u "$InstallDir\uninstall.ps1" }
  Say "시작 메뉴 > NetSec Lab"
}
Stop-Transcript | Out-Null
if ($rc -ne 0) { Write-Host "`n설치는 끝났지만 진단에서 문제가 나왔습니다. 위 '문제' 줄과 설치 기록($log)을 확인하세요." -ForegroundColor Yellow; exit 20 }
Write-Host "`n설치가 끝났습니다. 시작 메뉴의 'NetSec Lab 터미널'을 열고 netsec start 를 입력하세요." -ForegroundColor Green
Write-Host "사용법은 시작 메뉴 > NetSec Lab > 실습 안내서에 있습니다."
Write-Host "Wireshark가 없으면 https://www.wireshark.org/download.html 에서 설치하세요."
