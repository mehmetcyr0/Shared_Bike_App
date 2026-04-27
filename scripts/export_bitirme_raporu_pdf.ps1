# Bitirme raporu HTML -> PDF (Edge veya Chrome headless)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$htmlPath = Join-Path $root "docs\Bitirme_Calismasi_Raporu_Binelim.html"
$pdfPath = Join-Path $root "docs\Bitirme_Calismasi_Raporu_Binelim.pdf"

if (-not (Test-Path $htmlPath)) {
  Write-Error "HTML bulunamadi: $htmlPath"
}

# file:/// URL
$uri = "file:///" + ($htmlPath -replace "\\", "/")

$candidates = @(
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe"
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
)

$browser = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) {
  Write-Host "Edge veya Chrome bulunamadi. HTML'i manuel acip Yazdir > PDF olarak kaydedin:"
  Write-Host $htmlPath
  exit 1
}

if (Test-Path $pdfPath) { Remove-Item $pdfPath -Force }

# Chrome/Edge headless print (dosya flush icin kisa bekleme)
& $browser --headless=new --disable-gpu --no-pdf-header-footer --print-to-pdf="$pdfPath" "$uri"
for ($i = 0; $i -lt 15; $i++) {
  if (Test-Path $pdfPath) { break }
  Start-Sleep -Milliseconds 500
}

if (Test-Path $pdfPath) {
  Write-Host "PDF olusturuldu: $pdfPath"
} else {
  Write-Error "PDF olusturulamadi. Tarayicida HTML acip yazdirin: $htmlPath"
}
