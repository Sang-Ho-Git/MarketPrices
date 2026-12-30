# Download monthly archive files from GitHub Releases into <repo>\backup (only files not downloaded yet).
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$dir = Join-Path (Split-Path $PSScriptRoot -Parent) "backup"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
try {
  $rels = Invoke-RestMethod -Uri "https://api.github.com/repos/Sang-Ho-Git/MarketPrices/releases?per_page=100" -Headers @{ "User-Agent" = "marketprices-pc" }
} catch { Write-Host "backup: cannot read release list: $($_.Exception.Message)"; exit 0 }
$new = 0
foreach ($r in $rels) {
  foreach ($a in $r.assets) {
    $dst = Join-Path $dir $a.name
    if ((Test-Path $dst) -and ((Get-Item $dst).Length -eq $a.size)) { continue }
    $tmp = "$dst.part"
    try {
      Invoke-WebRequest -Uri $a.browser_download_url -OutFile $tmp -UseBasicParsing -Headers @{ "User-Agent" = "marketprices-pc" }
      if ((Get-Item $tmp).Length -ne $a.size) { throw "size mismatch" }
      Move-Item -Force $tmp $dst
      Write-Host "backup: downloaded $($a.name)"
      $new++
    } catch {
      Write-Host "backup: failed $($a.name): $($_.Exception.Message)"
      if (Test-Path $tmp) { Remove-Item -Force $tmp }
    }
  }
}
Write-Host "backup: $new new file(s), folder $dir"
