# FigCraft — Vibe Design
# Membuka FigCraft Desktop dalam mode kontrol (port 47800) dengan akses file
# dibatasi ke folder tempat skrip ini berada (design\figma).
# Port dan folder root harus sama dengan mcp.servers.figcraft di opencode.json.

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$app  = 'C:\Program Files\ArtCraft\FigCraft\figcraft.exe'
$port = 47800
$doc  = Join-Path $root 'AksesKu.figcraft'

function Show-Note($message) {
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show($message, 'FigCraft — Vibe Design') | Out-Null
}

if (-not (Test-Path $app)) {
  Show-Note "FigCraft tidak ditemukan di:`n$app"
  exit 1
}

if (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) {
  Show-Note "FigCraft sudah berjalan di port $port.`nSimpan pekerjaan lalu tutup jendelanya sebelum memakai launcher ini."
  exit 0
}

$argLine = "--control $port --automation-write-root `"$root`""
if (Test-Path $doc) { $argLine += " `"$doc`"" }

Start-Process -FilePath $app -ArgumentList $argLine -WorkingDirectory $root

# Tunggu port kontrol siap, lalu minta OpenCode memuat ulang konfigurasi MCP.
# Tanpa reload, OpenCode mempertahankan status "failed" dari percobaan sebelumnya
# walau FigCraft sudah hidup.
$ready = $false
for ($i = 0; $i -lt 40; $i++) {
  Start-Sleep -Milliseconds 500
  if (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) { $ready = $true; break }
}

if ($ready) {
  $cli = Get-Command opencode -ErrorAction SilentlyContinue
  if ($cli) {
    try { & $cli.Source api post /api/location/reload 2>&1 | Out-Null } catch { }
  }
} else {
  Show-Note "FigCraft tidak merespons di port $port.`n`nKalau FigCraft sudah terbuka tanpa mode kontrol: simpan pekerjaan, tutup jendelanya, lalu jalankan shortcut ini lagi."
}
