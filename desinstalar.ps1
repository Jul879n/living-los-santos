# Living Los Santos: desinstalador para Windows (PowerShell 5.1 o más nuevo).
#   powershell -ExecutionPolicy Bypass -File .\desinstalar.ps1 -Juego DIR [-Respaldo DIR] [-Simular]
# Restaura el respaldo más reciente no restaurado (o el indicado), verificando por SHA256. No toca los archivos de
# estado que el mod crea al jugar (scripts\ViIA.poli, ViIA.mem, ViIA.dano, ViIA.pand, ViIA.coima, ViDelitos.estado, logs).
# ESTADO: NO PROBADO en Windows.
[CmdletBinding()]
param([string]$Juego, [string]$Respaldo, [switch]$Simular)
$ErrorActionPreference = 'Stop'
function Alto($m) { Write-Host "  [ERROR] $m" -ForegroundColor Red; exit 1 }
function Sha($p) { (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash.ToLower() }
$G = if ($Juego) { $Juego } else { Read-Host 'Ruta de la carpeta del juego (donde está GTA5.exe)' }
if (-not (Test-Path -LiteralPath (Join-Path $G 'GTA5.exe'))) { Alto "En «$G» no hay GTA5.exe." }
$G = (Resolve-Path -LiteralPath $G).Path
if (Get-Process -Name GTA5, PlayGTAV -ErrorAction SilentlyContinue) { Alto 'El juego está abierto. Ciérralo primero.' }
$B = $Respaldo
if (-not $B) {
  $B = Get-ChildItem -LiteralPath (Join-Path $G 'LivingLosSantos-respaldo') -Directory -ErrorAction SilentlyContinue |
       Where-Object { $_.Name -notlike '*.restaurado' } | Sort-Object Name | Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $B -or -not (Test-Path -LiteralPath (Join-Path $B 'lista.tsv'))) { Alto "No hay respaldo pendiente en $G\LivingLosSantos-respaldo." }
Write-Host ("== Restaurando $B" + $(if ($Simular) { ' (SIMULACIÓN)' } else { '' }))
$lineas = @(Get-Content -LiteralPath (Join-Path $B 'lista.tsv') -Encoding UTF8); [array]::Reverse($lineas)
$n = 0
foreach ($l in $lineas) {
  $accion, $rel, $h = $l -split "`t"
  $dst = Join-Path $G ($rel -replace '/', '\')
  switch ($accion) {
    'creado' { Write-Host "  borrar    $rel"; if (-not $Simular) { Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue } }
    'reemplazado' {
      $src = Join-Path $B ('archivos\' + ($rel -replace '/', '\'))
      if (-not (Test-Path -LiteralPath $src)) { Alto "Falta $src en el respaldo." }
      Write-Host "  restaurar $rel"
      if (-not $Simular) {
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
        if ($rel -like 'mods/*') { Move-Item -LiteralPath $src -Destination $dst -Force } else { Copy-Item -LiteralPath $src -Destination $dst -Force }
        if ((Sha $dst) -ne $h) { Alto "SHA256 de $rel no coincide tras restaurar." }
      }
    }
    default { }
  }
  if ($accion -in 'creado', 'reemplazado') { $n++ }
}
if ($Simular) { Write-Host "== Simulación: $n acciones; no se cambió nada."; exit 0 }
Get-ChildItem -LiteralPath (Join-Path $G 'mods') -Recurse -Filter '*.lls-nuevo' -ErrorAction SilentlyContinue | Remove-Item -Force
Rename-Item -LiteralPath $B -NewName ((Split-Path $B -Leaf) + '.restaurado')
Write-Host "== Listo: $n archivos restaurados o borrados y verificados."
