# Keep the control port in sync with the FigCraft MCP clients.

$root = $PSScriptRoot
$app  = 'C:\Program Files\ArtCraft\FigCraft\figcraft.exe'
$port = 47800
$doc  = Join-Path $root 'AksesKu.figcraft'

function Show-Note($message) {
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show($message, 'FigCraft Port 47800') | Out-Null
}

function Test-ControlPort {
  $listeners = [System.Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()
  return $null -ne ($listeners | Where-Object Port -eq $port | Select-Object -First 1)
}

if (-not (Test-Path -LiteralPath $app -PathType Leaf)) {
  Show-Note "FigCraft tidak ditemukan di:`n$app"
  exit 1
}

if (Test-ControlPort) {
  Show-Note "Port $port sudah dipakai. Kalau FigCraft terbuka dalam mode kontrol, langsung lanjut dari Codex atau OpenCode."
  exit 0
}

if (Get-Process -Name figcraft -ErrorAction SilentlyContinue) {
  Show-Note "Simpan pekerjaan dan tutup FigCraft, lalu buka lagi lewat shortcut ini untuk mengaktifkan port $port."
  exit 1
}

$argLine = "--control $port --automation-read-root `"$root`" --automation-write-root `"$root`""
if (Test-Path -LiteralPath $doc -PathType Leaf) { $argLine += " `"$doc`"" }

try {
  $process = Start-Process -FilePath $app -ArgumentList $argLine -WorkingDirectory $root -PassThru -ErrorAction Stop
} catch {
  Show-Note "FigCraft gagal dibuka.`n$($_.Exception.Message)"
  exit 1
}

# Tunggu port kontrol siap, lalu minta OpenCode memuat ulang konfigurasi MCP.
# Tanpa reload, OpenCode mempertahankan status "failed" dari percobaan sebelumnya
# walau FigCraft sudah hidup.
$ready = $false
for ($i = 0; $i -lt 40; $i++) {
  if (Test-ControlPort) {
    $ready = $true
    break
  }
  if ($process.HasExited) { break }
  Start-Sleep -Milliseconds 500
}

if ($ready) {
  $cli = Get-Command opencode -ErrorAction SilentlyContinue
  if ($cli) {
    try { & $cli.Source api post /api/location/reload 2>&1 | Out-Null } catch { }
  }
} else {
  Show-Note "FigCraft tidak merespons di port $port.`n`nKalau FigCraft terbuka, simpan pekerjaan dan tutup jendelanya sebelum mencoba lagi."
  exit 1
}
