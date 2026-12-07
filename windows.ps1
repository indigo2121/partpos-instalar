# =============================================================================
#  PartPOS by PRESIONLAB · instalador para Windows 10 y 11
#
#  En PowerShell COMO ADMINISTRADOR, una sola línea:
#    irm https://raw.githubusercontent.com/indigo2121/partpos-instalar/main/windows.ps1 | iex
#
#  Copia pública: indigo2121/partpos-instalar/windows.ps1 (mantener iguales).
#  Este archivo es público y no contiene nada secreto: pide el código de acceso que PRESIONLAB entrega a cada
#  empresa, lo comprueba y con él baja y abre el instalador de PartPOS, que sigue guiando paso a paso.
#  Uso solo con autorización de PRESIONLAB. © 2026 PRESIONLAB. Todos los derechos reservados.
# =============================================================================
& {
  $ErrorActionPreference = "Stop"
  $ProgressPreference = "SilentlyContinue"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $repo = if ($env:PARTPOS_REPO) { $env:PARTPOS_REPO } else { "indigo2121/partpos" }
  $formato = '^(github_pat_|ghp_)[A-Za-z0-9_]{20,255}$'

  Clear-Host
  Write-Host ""
  Write-Host "  PartPOS" -NoNewline -ForegroundColor White; Write-Host "  by PRESIONLAB" -ForegroundColor DarkGray
  Write-Host "  Punto de venta para tiendas de repuestos" -ForegroundColor DarkGray
  Write-Host ""

  $yo = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
  if (-not $yo.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "  ✗ Abre PowerShell como administrador: clic derecho en el botón Inicio → «Terminal (Administrador)»" -ForegroundColor Red
    Write-Host "    o «Windows PowerShell (Administrador)», y vuelve a pegar el comando." -ForegroundColor Red
    return
  }

  function Comprobar($c) {
    try { Invoke-WebRequest -UseBasicParsing -Uri "https://api.github.com/repos/$repo" -Headers @{ Authorization = "Bearer $c"; "User-Agent" = "PartPOS-instalador" } -TimeoutSec 20 | Out-Null; return "ok" }
    catch {
      $s = 0; if ($_.Exception.Response) { $s = [int]$_.Exception.Response.StatusCode }
      if ($s -eq 401) { "invalido" } elseif ($s -eq 403 -or $s -eq 404) { "sin-acceso" } else { "sin-red" }
    }
  }

  $codigo = $null
  for ($i = 0; $i -lt 3; $i++) {
    $s = Read-Host "  Código de acceso (te lo dio PRESIONLAB; no se ve al escribirlo)" -AsSecureString
    $c = ([Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s))) -replace '\s', ''
    if (-not $c) { Write-Host "  No escribiste ningún código."; continue }
    if ($c -notmatch $formato) { Write-Host "  Ese no parece un código de acceso de PartPOS. Cópialo completo, desde github_pat_ hasta el final."; continue }
    Write-Host "  · Comprobando el código…" -ForegroundColor Gray
    switch (Comprobar $c) {
      "ok"         { $codigo = $c }
      "invalido"   { Write-Host "  Ese código no es válido o ya venció. Revisa que esté completo o pide uno nuevo a PRESIONLAB." }
      "sin-acceso" { Write-Host "  Ese código no tiene acceso a PartPOS. Pide uno nuevo a PRESIONLAB." }
      default      { Write-Host "  ✗ No pude hablar con GitHub. Revisa la conexión a internet y vuelve a intentarlo." -ForegroundColor Red; return }
    }
    if ($codigo) { break }
  }
  if (-not $codigo) { Write-Host "  ✗ No se pudo comprobar el código de acceso. Pide ayuda a PRESIONLAB." -ForegroundColor Red; return }
  Write-Host "  ✓ Código de acceso válido" -ForegroundColor Green

  $tmp = Join-Path $env:TEMP "partpos-instalar.ps1"
  try {
    Invoke-WebRequest -UseBasicParsing -Uri "https://api.github.com/repos/$repo/contents/instalador/windows.ps1?ref=main" `
      -Headers @{ Authorization = "Bearer $codigo"; Accept = "application/vnd.github.raw"; "User-Agent" = "PartPOS-instalador" } -OutFile $tmp -TimeoutSec 60
  } catch { Write-Host "  ✗ No pude bajar el instalador. Vuelve a intentarlo en un momento." -ForegroundColor Red; return }
  if (-not (Select-String -Path $tmp -Pattern "PartPOS by PRESIONLAB" -Quiet)) { Write-Host "  ✗ El instalador que bajé no es válido." -ForegroundColor Red; return }

  $env:PARTPOS_TOKEN = $codigo; $env:PARTPOS_REPO = $repo
  try { & (Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe") -NoProfile -ExecutionPolicy Bypass -File $tmp }
  finally { Remove-Item Env:PARTPOS_TOKEN -ErrorAction SilentlyContinue; Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
}
