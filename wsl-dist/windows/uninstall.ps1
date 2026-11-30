# netsec-lab 제거: 배포판(디스크 포함)과 바로가기만 지운다. WSL 기능과 다른 배포판은 그대로 둔다.
param([string]$Distro = "netsec-lab", [string]$InstallDir = "$env:LOCALAPPDATA\NetSecLab", [switch]$Yes)
$ErrorActionPreference = 'Continue'
$exists = (wsl.exe -l -q) -replace "`0", '' | Where-Object { $_.Trim() -eq $Distro }
if ($exists) {
  if (-not $Yes) {
    $a = Read-Host "실습 결과(captures)를 바탕 화면의 netsec-captures 폴더로 백업할까요? (Y/n)"
    if ($a -ne 'n' -and $a -ne 'N') {
      $dst = Join-Path ([Environment]::GetFolderPath('Desktop')) "netsec-captures-$(Get-Date -Format yyyyMMdd-HHmm)"
      Copy-Item "\\wsl.localhost\$Distro\home\student\netsec-lab\captures" $dst -Recurse -ErrorAction SilentlyContinue
      Write-Host "백업: $dst"
    }
  }
  wsl.exe --terminate $Distro *> $null
  wsl.exe --unregister $Distro
}
Remove-Item -Recurse -Force (Join-Path ([Environment]::GetFolderPath('Programs')) 'NetSec Lab') -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force $InstallDir -ErrorAction SilentlyContinue
# 이 스크립트가 설치 폴더 안에서 실행 중이면 폴더가 남는다. 끝난 뒤 지우도록 예약한다.
if (Test-Path $InstallDir) { Start-Process cmd.exe -ArgumentList "/c timeout /t 3 /nobreak >nul & rmdir /s /q `"$InstallDir`"" -WindowStyle Hidden }
# 시작 메뉴로 제거해도 Windows "설치된 앱" 목록에 남지 않게 Inno Setup 제거 항목을 지운다.
Remove-Item -Force 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{6E0C3F7A-2D7B-4C55-9A3E-5D1B2C0A2027}_is1' -ErrorAction SilentlyContinue
Write-Host "netsec-lab을 제거했습니다. WSL 기능 자체는 그대로 두었습니다."
