# Living Los Santos: guía de instalación

Living Los Santos es para **GTA V Legacy, build 1.0.3717.0** (el GTA V de PC «de siempre», `GTA5.exe`).
**No funciona con GTA V Enhanced** ni en GTA Online (Script Hook V cierra el juego al entrar a Online).

Instala todo **con el juego cerrado**. El instalador no descarga nada: lo que falte lo bajas tú con los enlaces de abajo.

## 1. Requisitos

| Qué | Versión probada | Dónde bajarlo | Para qué |
|---|---|---|---|
| GTA V Legacy | 1.0.3717.0 | Steam, Rockstar Games Launcher o Epic | el juego |
| Script Hook V (incluye `dinput8.dll`) | v3889.0 | http://www.dev-c.com/gtav/scripthookv/ | cargar mods de script |
| Script Hook V .NET **nightly** | 3.7.0 nightly 211 | https://github.com/scripthookvdotnet/scripthookvdotnet-nightly/releases | ejecutar `ViMods.cs` |
| .NET Framework 4.8 y Visual C++ v14 (solo Windows) | — | enlaces del README de Script Hook V .NET | requisito de SHVDN |
| OpenIV (solo para tener `OpenIV.asi`) | — | https://openiv.com/ | que el juego lea la carpeta `mods/` (textos y Euphoria) |
| Python 3.8 o más nuevo | probado con 3.14 | https://www.python.org/ (en Linux y Steam Deck ya viene) | textos es-CL, Euphoria y texturas del HUD |
| `magic.dat` de CodeWalker (opcional, para textos) | sha256 `dc35981f822e892ced3aa81d31e7a96927d573ee28f67417592b5afeaf330832` | https://raw.githubusercontent.com/dexyfex/CodeWalker/master/CodeWalker.Core/Resources/magic.dat | leer los RPF cifrados de **tu** juego |
| Euphoria de matt (opcional) | v1.1 | https://www.gta5-mods.com/misc/bass-dragon-s-euphoria-overhaul-w-i-p-v1-0 | físicas al caer y recibir golpes |
| GTA VI-Inspired HUD 2.8.2 (opcional, **no lo instales**) | 2.8.2 Legacy | https://github.com/Geckomacabre/GTA-VI-Inspired-HUD | el instalador saca de ahí solo las texturas que usa el pack |

Cómo dejar los requisitos en la carpeta del juego (donde está `GTA5.exe`):
- De Script Hook V: copia `ScriptHookV.dll` y `dinput8.dll`.
- De Script Hook V .NET nightly: copia `ScriptHookVDotNet-Loader.asi`, `ScriptHookVDotNet.dll`, `ScriptHookVDotNet2.dll`, `ScriptHookVDotNet3.dll` y `ScriptHookVDotNet.ini` (usa el `.ini` que trae el zip nightly; debe decir `ScriptsLocation="scripts"`).
- `OpenIV.asi`: en Windows, abre OpenIV → menú «Tools» → «ASI Manager» e instala «OpenIV.asi» (no verificado en este equipo, donde OpenIV se instaló con Wine). Crea también la carpeta `mods` junto a `GTA5.exe`.

Lo opcional que bajes (magic.dat, el `.oiv` de Euphoria, el `.oiv` del HUD) déjalo donde quieras y dale la ruta al instalador.
El `.rar` de Euphoria hay que descomprimirlo primero: sirve el `.oiv` o la carpeta `Manual Install`.

## 2. Qué hace el instalador

1. Revisa que el paquete esté completo (SHA256), que el juego esté cerrado y que tengas la build 1.0.3717.0, Script Hook V, Script Hook V .NET 3.7 y `OpenIV.asi`.
2. Revisa **antes de escribir nada** que los textos, Euphoria y las texturas se puedan aplicar.
3. Hace un respaldo con fecha en `LivingLosSantos-respaldo/AAAAMMDD-HHMMSS/` dentro de la carpeta del juego (con `lista.tsv` y el registro `instalacion.log`).
4. Copia los scripts a `scripts/` y los verifica por SHA256. Si ya tienes `0Harmony.dll` 2.4.3 o más nuevo, se conserva el tuyo.
5. Textos es-CL: toma `mods/x64b.rpf`, `mods/update/update.rpf` y `mods/update/update2.rpf` si ya existen (así respeta tus otros mods) o, si no, los originales del juego, cambia **solo** el `global.gxt2` de español (México) y deja el resultado en `mods/`. Comprueba que todas las demás entradas queden idénticas byte a byte. **Los archivos originales del juego nunca se tocan.**
6. Euphoria (si le das el archivo): agrega `physicstasks.ymt` a `mods/update/update.rpf`.

Opciones: `--sin-textos` (solo scripts), `--sin-euphoria`, `--simular` (revisa todo sin escribir), `--forzar` (otra build, bajo tu riesgo).

## 3. Windows

1. Descomprime el zip en cualquier carpeta (por ejemplo, Descargas).
2. Abre PowerShell en esa carpeta (clic derecho en la carpeta con Mayús → «Abrir ventana de PowerShell aquí»).
3. Primero simula:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Simular -Magic C:\ruta\magic.dat -Euphoria "C:\ruta\matt's Authentic Euphoria Overhaul.oiv" -HudGta6 "C:\ruta\GTA VI-Inspired HUD.oiv"
   ```
4. Si todo sale [OK], repite sin `-Simular`. Si el juego está en `C:\Program Files`, abre PowerShell como administrador.
5. Si el instalador no encuentra el juego, te pregunta la ruta (o usa `-Juego "C:\...\Grand Theft Auto V"`).

Sin Python se instalan solo los scripts (sin textos, Euphoria ni texturas del HUD).
> Estado: `instalar.ps1` y `desinstalar.ps1` **no se han probado en Windows** todavía.

## 4. Linux, Steam Deck, Proton y Heroic

1. Descomprime el zip (en Steam Deck, en modo escritorio).
2. En una terminal, dentro de la carpeta:
   ```bash
   ./instalar.sh --simular --magic ~/Descargas/magic.dat \
     --euphoria ~/Descargas/"mAEO v1.1/matt's Authentic Euphoria Overhaul.oiv" \
     --hud-gta6 ~/Descargas/GTA-VI-Inspired-HUD.oiv
   ./instalar.sh --magic ~/Descargas/magic.dat --euphoria ... --hud-gta6 ...
   ```
   El instalador busca el juego en las bibliotecas de Steam (también la tarjeta SD) y en la configuración de Heroic. Si no lo encuentra, te pregunta la ruta (o usa `--juego "/ruta/Grand Theft Auto V"`).
3. **Imprescindible con Proton/Wine**: el cargador ASI (`dinput8.dll`) solo funciona si Wine usa la DLL nativa:
   - Heroic: Ajustes del juego → «Variables de entorno»: `WINEDLLOVERRIDES` = `dinput8=n,b` (así está en el equipo donde se probó, con GE-Proton).
   - Steam: Propiedades → Opciones de lanzamiento: `WINEDLLOVERRIDES="dinput8=n,b" %command%` (no probado con Steam).

## 5. Ajustes del juego

- **Idioma**: los textos corregidos son los de **Español (México)**. En el equipo de prueba el idioma se fijó con `commandline.txt` (junto a `GTA5.exe`) con la línea `-rglLanguage=es-MX`. Con Steam o el Rockstar Games Launcher el idioma se elige en el launcher (no verificado). Con «Español» de España o en inglés verás los textos originales.
- **Mando**: los avisos del pack muestran botones de **mando Xbox**; con teclado y ratón se muestra la tecla. Un mando Xbox (o uno que Steam presente como Xbox) es lo recomendado; con otros mandos no está probado.
- Unidades: el pack sigue la opción de unidades del juego; usa el sistema métrico.

## 6. En el juego

- Abre la guía del pack: mantén la **cruceta izquierda** (se abre tu expediente) y presiona **Y** (con teclado, **TAB**). La primera vez el juego te lo recuerda.
- Opciones de la IA: mantén **Select (Vista) ~2 s** con el mando → «OPCIONES DEL HUD» (según `ViIA.ini`), o edita `scripts/ViIA.ini` con el juego cerrado.
- Para apagar toda la IA sin desinstalar: crea el archivo vacío `scripts/ViIA.off`.

## 7. Desinstalar

- Linux: `./desinstalar.sh --juego "/ruta/Grand Theft Auto V"` (agrega `--simular` para ver qué haría).
- Windows: `powershell -ExecutionPolicy Bypass -File .\desinstalar.ps1 -Juego "C:\...\Grand Theft Auto V"`.

Restaura el respaldo más reciente: borra lo que el pack creó, devuelve lo que reemplazó y lo verifica por SHA256.
Si instalaste varias veces, cada desinstalación deshace una instalación (o elige otra con `--respaldo` / `-Respaldo`).
Los archivos que el mod crea al jugar (`ViIA.poli`, `ViIA.mem`, `ViIA.dano`, `ViIA.pand`, `ViIA.coima`, `ViDelitos.estado`, `ViMods.log`) quedan en `scripts/`: bórralos a mano si quieres empezar de cero.
Para quitar solo Euphoria: desinstala y vuelve a instalar con `--sin-euphoria`.

## 8. Problemas comunes

| Síntoma | Qué revisar |
|---|---|
| El juego no carga los scripts | Que exista `ScriptHookVDotNet.log` en la carpeta del juego y diga «Successfully compiled ViMods.cs». Si no hay log: falta `dinput8.dll`/`ScriptHookV.dll`, o en Proton falta `WINEDLLOVERRIDES=dinput8=n,b`. Si Script Hook V dice que la versión no es compatible: tu juego no es la 1.0.3717.0. Usa SHVDN **nightly** 3.7 (la 3.6.0 estable no sirve con builds recientes). |
| Textos en inglés o sin corregir | Idioma del juego en Español (México); que esté `OpenIV.asi` y la carpeta `mods/` con los tres RPF; que no hayas instalado con `--sin-textos`. |
| «Tus RPF están cifrados» | Falta `--magic` (o `-Magic`) con el `magic.dat` de CodeWalker. |
| Bajones de fps | Baja `[Ciudad] Nivel` (0 a 2), `[IA] EventosTope` o `Realismo` en `ViIA.ini`; baja la densidad de población del juego. MangoHud **no** es necesario (solo se usó para medir). |
| Texturas que no aparecen (estrellas, armas, botones) | Instalaste sin `--hud-gta6`: el mod funciona, pero dibuja sin esas texturas. Repite con la descarga del HUD 2.8.2. |
| Algo falla tras instalar | Desinstala (restaura el respaldo) y revisa `LivingLosSantos-respaldo/…/instalacion.log` y `scripts/ViMods.log`. |

## 9. Compatibilidad

- **No lo uses junto a GTA6Hud (GTA VI-Inspired HUD), ViExtras ni otros mods de policía, búsqueda o IA de peatones**: chocan con la policía por testigos, la búsqueda y los avisos del pack. El instalador te avisa si ve `GTA6Hud.dll` o `ViExtras.dll` en `scripts/`.
- Otros mods que también cambian `mods/update/update.rpf`, `update2.rpf` o `x64b.rpf` se respetan: el parche parte de tu copia en `mods/` y solo cambia el `global.gxt2` en español y `physicstasks.ymt`.
- Solo GTA V Legacy 1.0.3717.0. No sirve en Enhanced ni en Online.
