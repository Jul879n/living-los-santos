# Living Los Santos: instalador para Windows (PowerShell 5.1 o más nuevo).
# Uso (en PowerShell, dentro de la carpeta del paquete):
#   powershell -ExecutionPolicy Bypass -File .\instalar.ps1 [-Juego DIR] [-Magic magic.dat | -Claves DIR]
#        [-Euphoria RUTA] [-SinEuphoria] [-SinTextos] [-HudGta6 RUTA] [-Simular] [-Forzar] [-Si]
# Mismas opciones que instalar.sh (ver GUIA-INSTALACION.md). Los textos y Euphoria necesitan Python 3.8+;
# sin Python se instalan solo los scripts. Sin descargas desde internet.
# ESTADO: NO PROBADO en Windows (no había PowerShell en el equipo donde se preparó). Revisar antes de publicar.
[CmdletBinding()]
param(
  [string]$Juego, [string]$Magic, [string]$Claves, [string]$Euphoria, [switch]$SinEuphoria, [switch]$SinTextos,
  [string]$HudGta6, [switch]$Simular, [switch]$Forzar, [switch]$Si
)
$ErrorActionPreference = 'Stop'
$Aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$Lls = Join-Path $Aqui 'herramientas\lls.py'
$env:PYTHONIOENCODING = 'utf-8'
function Ok($m) { Write-Host "  [OK] $m" }
function Aviso($m) { Write-Host "  [AVISO] $m" -ForegroundColor Yellow }
function Alto($m) { Write-Host "  [ERROR] $m" -ForegroundColor Red; exit 1 }
function Paso($m) { Write-Host ""; Write-Host "== $m" }
function Sha($p) { (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash.ToLower() }
function VerPE($p) {
  $v = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($p)
  "$($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart)"
}
$Utf8 = New-Object System.Text.UTF8Encoding $false

Paso ("Living Los Santos" + $(if ($Simular) { ' - SIMULACIÓN: no se escribe nada' } else { '' }))
$sums = Join-Path $Aqui 'SHA256SUMS'
if (Test-Path $sums) {
  foreach ($l in Get-Content -LiteralPath $sums -Encoding UTF8) {
    $h, $rel = $l -split '  ', 2
    $p = Join-Path $Aqui ($rel -replace '/', '\')
    if (-not (Test-Path -LiteralPath $p) -or (Sha $p) -ne $h) { Alto "El paquete está incompleto o dañado ($rel). Vuelve a descomprimirlo." }
  }
  Ok 'paquete íntegro (SHA256SUMS)'
}

# ---- Python (solo para textos, Euphoria y texturas del HUD)
$Py = $null
foreach ($c in @(@('py', '-3'), @('python'), @('python3'))) {
  if (Get-Command $c[0] -ErrorAction SilentlyContinue) {
    $a = @($c | Select-Object -Skip 1)
    & $c[0] @a -c 'import sys; sys.exit(sys.version_info < (3, 8))' 2>$null
    if ($LASTEXITCODE -eq 0) { $Py = $c; break }
  }
}
function Lls([string[]]$argv) {
  $a = @($Py | Select-Object -Skip 1) + @('-I', $Lls) + $argv
  & $Py[0] @a | ForEach-Object { Write-Host "  $_" }
  return $LASTEXITCODE
}

# ---- 1. carpeta del juego (rutas de registro y de Steam/Epic NO verificadas en Windows real)
function Es-Juego($d) { $d -and (Test-Path -LiteralPath (Join-Path $d 'GTA5.exe')) }
function Buscar-Juego {
  $c = @()
  foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Rockstar Games\Grand Theft Auto V', 'HKLM:\SOFTWARE\Rockstar Games\Grand Theft Auto V') {
    try { $c += (Get-ItemProperty -Path $k -ErrorAction Stop).InstallFolder } catch {}
  }
  try {
    $steam = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -ErrorAction Stop).InstallPath
    $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path $vdf) {
      foreach ($m in Select-String -LiteralPath $vdf -Pattern '"path"\s+"(.+)"') {
        $c += (Join-Path ($m.Matches[0].Groups[1].Value -replace '\\\\', '\') 'steamapps\common\Grand Theft Auto V')
      }
    }
  } catch {}
  $man = 'C:\ProgramData\Epic\EpicGamesLauncher\Data\Manifests'
  if (Test-Path $man) {
    foreach ($f in Get-ChildItem $man -Filter *.item) { try { $c += (Get-Content $f.FullName -Raw | ConvertFrom-Json).InstallLocation } catch {} }
  }
  $c += 'C:\Program Files\Rockstar Games\Grand Theft Auto V', 'C:\Program Files (x86)\Steam\steamapps\common\Grand Theft Auto V', 'C:\Program Files\Epic Games\GTAV'
  foreach ($d in $c) { if (Es-Juego $d) { return $d } }
  return $null
}
Paso 'Carpeta del juego'
$G = if ($Juego) { $Juego } else { Buscar-Juego }
if (-not (Es-Juego $G)) {
  if ($Si) { Alto 'No encontré GTA5.exe. Indica la carpeta con -Juego "C:\ruta\Grand Theft Auto V".' }
  $G = Read-Host '  No encontré el juego. Escribe la ruta de la carpeta donde está GTA5.exe'
  if (-not (Es-Juego $G)) { Alto "En «$G» no hay GTA5.exe." }
}
$G = (Resolve-Path -LiteralPath $G).Path; Ok $G

# ---- 2. requisitos
Paso 'Requisitos'
if (Get-Process -Name GTA5, PlayGTAV -ErrorAction SilentlyContinue) { Alto 'El juego está abierto. Ciérralo y vuelve a ejecutar el instalador.' }
Ok 'el juego está cerrado'
$ver = VerPE (Join-Path $G 'GTA5.exe')
if ($ver -eq '1.0.3717.0') { Ok "GTA5.exe $ver (GTA V Legacy build 3717)" }
elseif ($Forzar) { Aviso "GTA5.exe ${ver}: el pack se probó solo con 1.0.3717.0 (sigues por -Forzar)" }
else { Alto "GTA5.exe es $ver; el pack es para GTA V Legacy 1.0.3717.0 (no Enhanced). Usa -Forzar bajo tu riesgo." }
if (-not (Test-Path (Join-Path $G 'ScriptHookV.dll'))) { Alto 'Falta ScriptHookV.dll (Script Hook V de Alexander Blade; ver GUIA-INSTALACION.md).' }
Ok ("ScriptHookV.dll " + (VerPE (Join-Path $G 'ScriptHookV.dll')))
if (-not (Test-Path (Join-Path $G 'dinput8.dll'))) { Aviso 'No veo dinput8.dll (cargador ASI de Script Hook V). Si usas otro cargador ASI, ignora este aviso.' }
$shvdn = Join-Path $G 'ScriptHookVDotNet3.dll'
if (-not (Test-Path $shvdn)) { Alto 'Falta ScriptHookVDotNet3.dll (Script Hook V .NET 3.7 nightly).' }
$sv = VerPE $shvdn
if ($sv -notlike '3.7.0.*') { Alto "ScriptHookVDotNet3 es $sv; se necesita 3.7.0 nightly (probado: nightly 211)." }
if ([int]($sv.Split('.')[3]) -ge 211) { Ok "ScriptHookVDotNet3 $sv" } else { Aviso "ScriptHookVDotNet3 ${sv}: probado con 3.7.0 nightly 211; si algo falla, actualiza." }
if (-not ((Test-Path (Join-Path $G 'ScriptHookVDotNet-Loader.asi')) -or (Test-Path (Join-Path $G 'ScriptHookVDotNet.asi')))) { Alto 'Falta ScriptHookVDotNet-Loader.asi (viene en el zip de SHVDN nightly).' }
$ini = Join-Path $G 'ScriptHookVDotNet.ini'
if (Test-Path $ini) {
  if (Select-String -LiteralPath $ini -Pattern '^ScriptsLocation *= *"?scripts"?' -Quiet) { Ok 'ScriptHookVDotNet.ini: ScriptsLocation = scripts' }
  else { Aviso 'ScriptHookVDotNet.ini no usa ScriptsLocation="scripts": el mod no cargará desde otra carpeta.' }
} else { Aviso 'No hay ScriptHookVDotNet.ini (usa el que trae el zip de SHVDN nightly).' }
$Txt = -not $SinTextos
if (-not (Test-Path (Join-Path $G 'OpenIV.asi'))) {
  Aviso 'Falta OpenIV.asi: sin él el juego no lee la carpeta mods\. Se instalan solo los scripts (sin textos ni Euphoria).'
  $Txt = $false; $SinEuphoria = $true
} else { Ok 'OpenIV.asi (carpeta mods\)' }
foreach ($x in 'GTA6Hud.dll', 'ViExtras.dll') {
  if (Test-Path (Join-Path $G "scripts\$x")) { Aviso "Tienes scripts\$x: GTA6Hud/ViExtras NO son compatibles con este pack (ver GUIA-INSTALACION.md)." }
}
if (-not $Py -and ($Txt -or $Euphoria -or $HudGta6)) {
  Aviso 'No encontré Python 3.8+: se instalan solo los scripts (sin textos, Euphoria ni texturas del HUD). Instala Python desde python.org y repite.'
  $Txt = $false; $SinEuphoria = $true; $HudGta6 = $null
}

# ---- 3. revisión previa (antes de escribir nada)
if (-not $SinEuphoria -and -not $Euphoria) {
  $e = Get-ChildItem -LiteralPath (Join-Path $Aqui 'euphoria') -Recurse -Include *.oiv, physicstasks.ymt -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($e) { $Euphoria = $e.FullName }
}
if ($SinEuphoria) { $Euphoria = $null }
$TmpK = $null
$ArgsA = @()
if ($Txt -or $Euphoria) {
  Paso ('Textos es-CL' + $(if ($Euphoria) { ' + Euphoria' } else { '' }) + ' (revisión previa)')
  if (-not $Claves -and $Magic) {
    if (-not (Test-Path -LiteralPath $Magic)) { Alto "No existe $Magic" }
    $TmpK = Join-Path ([IO.Path]::GetTempPath()) ("lls-claves-" + [guid]::NewGuid())
    $Claves = $TmpK
    if ((Lls @('claves', '--exe', (Join-Path $G 'GTA5.exe'), '--magic', $Magic, '--salida', $Claves)) -ne 0) { Alto 'No se pudieron derivar las claves.' }
  }
  $ArgsA = @('--juego', $G, '--textos', (Join-Path $Aqui 'textos'), '--claves', $(if ($Claves) { $Claves } else { '-' }))
  if (-not $Txt) { $ArgsA += '--sin-textos' }
  if ($Euphoria) { $ArgsA += @('--euphoria', $Euphoria) }
  $rc = Lls (@('aplicar') + $ArgsA + @('--simular'))
  if ($rc -eq 4) { Alto 'Tus RPF están cifrados: agrega -Magic C:\ruta\magic.dat (ver GUIA-INSTALACION.md) o usa -SinTextos.' }
  if ($rc -ne 0) { Alto "La revisión de textos falló (código $rc)." }
}
$Lista6 = Join-Path $Aqui 'terceros\texturas-gta6hud.tsv'
if ($HudGta6) {
  Paso 'Texturas de GTA VI-Inspired HUD (revisión previa)'
  if ((Lls @('terceros', '--fuente', $HudGta6, '--lista', $Lista6, '--destino', (Join-Path $G 'scripts'), '--simular')) -ne 0) {
    Alto 'La descarga del HUD no tiene todas las texturas esperadas (¿no es la 2.8.2?).'
  }
}

# ---- 4. espacio
$nec = 60MB; if ($Txt -or $Euphoria) { $nec += 3GB }
$libre = (Get-PSDrive -Name (Split-Path -Qualifier $G).TrimEnd(':')).Free
if ($libre -lt $nec) { Alto ("Poco espacio libre: {0:N0} MiB; se necesitan ~{1:N0} MiB." -f ($libre / 1MB), ($nec / 1MB)) }
Ok ("espacio libre: {0:N0} MiB" -f ($libre / 1MB))
$scriptsList = Get-Content -LiteralPath (Join-Path $Aqui 'juego\scripts.sha256') -Encoding UTF8 | ForEach-Object { $h, $r = $_ -split '  ', 2; [pscustomobject]@{ H = $h; R = $r } }
if ($Simular) {
  Paso 'Simulación terminada: todo está listo para instalar (no se escribió nada).'
  Write-Host "  Se copiarían $($scriptsList.Count) archivos a $G\scripts."
  if ($TmpK) { Remove-Item -Recurse -Force $TmpK }
  exit 0
}

# ---- 5. respaldo e instalación
$B = Join-Path $G ('LivingLosSantos-respaldo\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force -Path $B | Out-Null
Start-Transcript -LiteralPath (Join-Path $B 'instalacion.log') | Out-Null
$L = Join-Path $B 'lista.tsv'; [IO.File]::WriteAllText($L, '', $Utf8)
function Respaldar($rel, [switch]$Mover) {   # $rel con '/', relativo a la carpeta del juego
  $src = Join-Path $G ($rel -replace '/', '\')
  if (Test-Path -LiteralPath $src) {
    $dst = Join-Path $B ('archivos\' + ($rel -replace '/', '\'))
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    if ($Mover) { Move-Item -LiteralPath $src -Destination $dst } else { Copy-Item -LiteralPath $src -Destination $dst }
    [IO.File]::AppendAllText($L, "reemplazado`t$rel`t$(Sha $dst)`n", $Utf8)
  } else { [IO.File]::AppendAllText($L, "creado`t$rel`t-`n", $Utf8) }
}
Paso "Respaldo en $B"
Paso 'Scripts'
foreach ($e in $scriptsList) {
  $rel = "scripts/$($e.R)"; $dst = Join-Path $G ($rel -replace '/', '\')
  if ($e.R -eq '0Harmony.dll' -and (Test-Path $dst)) {
    if ([version](VerPE $dst) -ge [version]'2.4.3.0') { Ok "0Harmony.dll $(VerPE $dst) ya instalado (se conserva)"; continue }
  }
  Respaldar $rel
  New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
  Copy-Item -LiteralPath (Join-Path $Aqui ('juego\scripts\' + ($e.R -replace '/', '\'))) -Destination $dst -Force
  if ((Sha $dst) -ne $e.H -and $e.R -ne '0Harmony.dll') { Alto "SHA256 de $rel no coincide tras copiar." }
}
Ok "$($scriptsList.Count) archivos copiados y verificados (SHA256)"
if ($HudGta6) {
  Paso 'Texturas de GTA VI-Inspired HUD (desde tu descarga)'
  foreach ($l in Get-Content -LiteralPath $Lista6 -Encoding UTF8) { if ($l -and -not $l.StartsWith('#')) { Respaldar ('scripts/' + ($l -split "`t")[0]) } }
  if ((Lls @('terceros', '--fuente', $HudGta6, '--lista', $Lista6, '--destino', (Join-Path $G 'scripts'))) -ne 0) { Alto 'Fallo al copiar texturas.' }
}
if ($Txt -or $Euphoria) {
  Paso 'Textos es-CL en mods\ (minutos; los RPF originales no se tocan)'
  $nuevos = Join-Path $B 'rpf-nuevos.tsv'
  if ((Lls (@('aplicar') + $ArgsA + @('--lista', $nuevos))) -ne 0) { Alto 'Falló la aplicación de textos.' }
  foreach ($l in Get-Content -LiteralPath $nuevos -Encoding UTF8) {
    $rel, $h = $l -split "`t"; $dst = Join-Path $G ('mods\' + ($rel -replace '/', '\'))
    Respaldar "mods/$rel" -Mover
    Move-Item -LiteralPath "$dst.lls-nuevo" -Destination $dst
    if ((Sha $dst) -ne $h) { Alto "SHA256 de mods\$rel no coincide." }
    Ok "mods\$rel (SHA256 $h)"
  }
}
if ($TmpK) { Remove-Item -Recurse -Force $TmpK }
Paso 'Listo'
Write-Host "  Respaldo y registro: $B"
Write-Host '  En el juego: idioma Español (México) y, si usas mando, mando Xbox. La guía está en el menú de pausa -> «GUÍA DE LIVING LOS SANTOS» (si tu versión la incluye).'
Write-Host "  Para desinstalar: powershell -ExecutionPolicy Bypass -File .\desinstalar.ps1 -Juego `"$G`""
Stop-Transcript | Out-Null
