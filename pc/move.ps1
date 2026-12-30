# Move the MarketPrices folder on this PC and fix the schedule. Paste into PowerShell:
#   irm https://raw.githubusercontent.com/Sang-Ho-Git/MarketPrices/main/pc/move.ps1 | iex
$ErrorActionPreference = "Stop"
$old = Join-Path $env:USERPROFILE "MarketPrices"
$task = Get-ScheduledTask -TaskName "MarketPrices" -ErrorAction SilentlyContinue
if ($task -and $task.Actions[0].Arguments -match '"([^"]+)\\pc\\update\.bat"') { $old = $Matches[1] }
if (-not (Test-Path (Join-Path $old ".git"))) { throw "Current folder not found: $old" }
Write-Host "Current folder: $old"
$new = (Read-Host "New folder path (example: D:\folder\name)").Trim().Trim('"')
if (-not $new) { throw "No path entered." }
if ((Test-Path $new) -and (Get-ChildItem -Force $new | Select-Object -First 1)) {
  $new = Join-Path $new "MarketPrices"
  Write-Host "That folder is not empty, so a subfolder is used: $new"
}
if ($task) { Stop-ScheduledTask -TaskName "MarketPrices" -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
Write-Host "Moving files..."
robocopy $old $new /E /MOVE /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Move failed (robocopy code $LASTEXITCODE). Nothing else was changed." }
if (-not (Test-Path (Join-Path $new "pc\update.bat"))) { throw "Move looks incomplete: $new" }

$bat = Join-Path $new "pc\update.bat"
$action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c start `"`" /min `"$bat`""
$days = "Monday","Tuesday","Wednesday","Thursday","Friday"
$t1 = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $days -At "08:30"
$t2 = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $days -At "16:30"
$set = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName "MarketPrices" -Action $action -Trigger $t1,$t2 -Settings $set -Force | Out-Null
Write-Host ""
Write-Host "Done. New folder: $new"
Write-Host "Running one update now to check (minimized window). Log: $new\pc\last-run.log"
Start-ScheduledTask -TaskName "MarketPrices"
