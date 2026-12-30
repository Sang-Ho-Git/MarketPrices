@echo off
rem MarketPrices: collect auction data on this PC (Korean network) and push it to GitHub.
rem Run by Windows Task Scheduler. Log: pc\last-run.log
setlocal
cd /d "%~dp0.."
set PYTHONUTF8=1
set REFRESH_DAYS=10
set PY=python
where python >nul 2>nul || set PY=py
(
  echo ==== %date% %time%
  git pull --rebase origin main
  %PY% scripts\fetch.py
  git add -A data
  git diff --cached --quiet || git commit -m "data: PC update"
  git pull --rebase origin main
  git push origin HEAD:main
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0backup.ps1"
  echo ==== done %time%
) > pc\last-run.log 2>&1
endlocal
