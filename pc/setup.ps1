# MarketPrices PC setup. Paste this one line into PowerShell:
#   irm https://raw.githubusercontent.com/Sang-Ho-Git/MarketPrices/main/pc/setup.ps1 | iex
$ErrorActionPreference = "Stop"
$repo = Join-Path $env:USERPROFILE "MarketPrices"

Write-Host "[1/4] Checking git and python..."
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git is not installed." }
if (-not (Get-Command python -ErrorAction SilentlyContinue) -and -not (Get-Command py -ErrorAction SilentlyContinue)) { throw "python is not installed." }

Write-Host "[2/4] Downloading the repository to $repo ..."
if (-not (Test-Path (Join-Path $repo ".git"))) {
  git clone -c core.autocrlf=false https://github.com/Sang-Ho-Git/MarketPrices.git $repo
}
git -C $repo config core.autocrlf false
git -C $repo config user.name "pc-update"
git -C $repo config user.email "pc-update@users.noreply.github.com"

Write-Host "[3/4] data.go.kr service key (stored only on this PC, input is hidden)"
$sec = Read-Host "Paste the service key and press Enter" -AsSecureString
$key = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)).Trim()
if (-not $key) { throw "No key entered." }
[Environment]::SetEnvironmentVariable("DATA_GO_KR_KEY", $key, "User")

Write-Host "      Checking GitHub login (a browser window may open the first time)..."
git -C $repo push --dry-run origin HEAD:main
if ($LASTEXITCODE -ne 0) { throw "GitHub login failed. Run setup again." }

Write-Host "[4/4] Registering the schedule (weekdays 08:30 and 16:30; runs late if the PC was off)..."
$bat = Join-Path $repo "pc\update.bat"
$action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c start `"`" /min `"$bat`""
$days = "Monday","Tuesday","Wednesday","Thursday","Friday"
$t1 = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $days -At "08:30"
$t2 = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $days -At "16:30"
$set = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName "MarketPrices" -Action $action -Trigger $t1,$t2 -Settings $set -Force | Out-Null

Write-Host ""
Write-Host "Done. Running the first update now (a minimized window; takes a few minutes)."
Write-Host "Log file: $repo\pc\last-run.log"
Start-ScheduledTask -TaskName "MarketPrices"
