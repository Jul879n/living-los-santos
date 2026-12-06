# Inventario del paquete Living Los Santos (borrador para revisión, 2026-12-06)

Base: `fix59` (instalado hoy); arte actualizado a `fix62`. Nada está publicado. ⚠ = **requiere permiso del autor** (o decisión) antes de publicar.
Fuentes revisadas en disco: `gta5-legacy-mods/vihud/upstream-2.8.2/assembly.xml` (licencia del HUD, línea 296) y sus `LICENSE`,
`gta5-mods/euphoria/page.html` (página de gta5-mods.com guardada), `gta5-mods/shvdn-nightly/*.zip` (`Licenses/LICENSE.txt`),
`gta5-mods/shv/x/readme.txt`, `gta5-legacy-mods/harmony-2.4.3/LICENSE`, `gta5-mods/ref-gta6/`, `gta5-mods/es-cl2/PASOS.md`.

## 1. Lo que va dentro del zip (construcción normal, sin `--con-terceros`)

| Archivo (en el paquete) | Origen | Autor | Licencia / permiso conocido | ¿Redistribuible? | Alternativa |
|---|---|---|---|---|---|
| `juego/scripts/ViMods.cs` | `fixNN/ViMods.cs` | autor del pack (escrito con agentes) | **por decidir** (ver README) | Sí, es propio. ⚠ leve: varios módulos replican medidas y conductas del HUD y de ViExtras estudiando su código descompilado (comentarios con líneas `GTA6Hud.cs:…`, «ex-ViExtras»); no se halló código copiado, pero conviene avisar a FBICat/Geckomacabre | — |
| `juego/scripts/ViIA.ini`, `ViDelitos.sitios` | `fixNN/` | autor del pack | por decidir | Sí | — |
| `juego/scripts/Hud/Perfil/*.svg|png` (6+6), `Hud/Controllers/Xbox/glyph_{cross,circle,square,triangle,l1,r1,l2,dpad_*}.png` (11), `Hud/Interactions/ring/ring_*.png` (16), `Hud/Wanted/star_{white,red,hollow}.png` y `police_{vehicle,face,clothes,weapon,cctv}.png` (8) | fix62: **arte propio** dibujado a mano en SVG (`fix62/arte/perfil.py`, `hud.py`, `rasterizar.sh`); emblemas de perfil = familia de caras de diablito inspirada en el perfil criminal de GTA 6 (idea y paleta) pero dibujada a mano desde cero con forma propia (cuernos, proporción, cejas, colmillo, contorno); ⚠ leve: la idea es reconocible a propósito (pedido del usuario); glifos con letras trazadas a mano, sin fuente ni logo de Microsoft | autor del pack | por decidir | Sí | — |
| ~~`juego/scripts/Hud/WeaponsHalo/recorte.txt`~~ | fix62: ya no va; ViMods.cs mide el recorte al cargar desde los PNG del jugador | — | — | — | — |
| `juego/scripts/0Harmony.dll` (2.4.3, net48) | `gta5-legacy-mods/harmony-2.4.3/` (NuGet Lib.Harmony) | Andreas Pardeike | MIT (`licencias/Harmony-LICENSE.txt`) | Sí, con la licencia al lado | Que el jugador la baje de NuGet |
| `textos/x64b.tsv`, `update2.tsv`, `update.tsv` (3012 cadenas, 380 KB) | diferencias es-MX → es-CL de `global.gxt2` (`es-cl2/trabajo/v2`) | textos base: Rockstar Games; corrección es-CL: autor del pack | Sin licencia de Rockstar. Solo se distribuyen las cadenas **cambiadas** (959 + 1924 + 129 de 93 160) y un SHA1 recortado del original, no los `global.gxt2` completos | ⚠ Zona gris habitual de los mods de traducción (texto derivado). Decisión del autor | Distribuir solo las reglas (`es-cl2/tools/escl_base.py`) y generar el parche en el equipo del jugador (más frágil) |
| `textos/objetivos.json` | propio | autor del pack | por decidir | Sí (rutas y SHA256) | — |
| `herramientas/lls.py` | nuevo (este paquete) | autor del pack | por decidir. Reimplementa el algoritmo público de CodeWalker `GTA5Keys.UseMagicData` | Sí | — |
| `herramientas/rpf7ng.py`, `ngcrypt.py`, `gxt2.py` | `es-cl2/tools/` (copias sin cambios) | autor del pack | por decidir. `ngcrypt.py` sigue `GTACrypto.cs` de CodeWalker | Sí. Licencia de CodeWalker **no verificada en disco** (no hay LICENSE en `es-cl2/ref/`) | — |
| `herramientas/hashes_gta5.json` | SHA1 publicados en `GTAKeys.cs` de CodeWalker | dexyfex (CodeWalker) | ídem, no verificada | Probable sí (son hashes, no claves) | Generarlo en el equipo con `keysearch.py extraer` |
| `instalar.*`, `desinstalar.*`, `construir.sh`, `pruebas/` | nuevo | autor del pack | por decidir | Sí | — |
| `README.md`, `GUIA-INSTALACION.md`, `INSTALL.md`, `INVENTARIO.md` | nuevo | autor del pack | por decidir | Sí | — |
| `terceros/texturas-gta6hud.tsv` | generado por `construir.sh` | — | lista de nombres y SHA256, sin imágenes | Sí | — |

**Nunca van en el paquete:** claves de GTA V, `magic.dat`, `global.gxt2` completos, RPF del juego, `physicstasks.ymt`,
archivos de estado (`ViIA.poli`, `ViIA.mem`, `ViIA.dano`, `ViIA.pand`, `ViIA.coima`, `ViDelitos.estado`, `*.log`).

## 2. Lo que el mod usa pero NO va en el zip (⚠ permiso pendiente)

| Archivo | Origen | Autor | Licencia / permiso conocido | ¿Redistribuible? | Alternativa implementada |
|---|---|---|---|---|---|
| ⚠ `scripts/Hud/Weapons/weapon_*.png` (127) | copia idéntica de GTA VI-Inspired HUD 2.8.2 (`content/scripts/Hud/Weapons`) | FBICat (mantenido por Geckomacabre) | «Personal use. By FBICat. Contains art cut from Rockstar's official GTA VI media» (assembly.xml l.296) | **No** sin permiso de FBICat | `instalar --hud-gta6 RUTA`: copia desde la descarga del jugador, verificando SHA256 (`terceros/texturas-gta6hud.tsv`) |
| ✔ `scripts/Hud/Wanted/*.png`, `Controllers/Xbox/glyph_*.png`, `Interactions/ring/ring_*.png` | fix62: **reemplazados por arte propio** (sección 1), mismo nombre | — | — | — | Los no usados (`Wanted/star.png`, `star_grey.png`, `glyph_lstick.png`, `UI/disc.png`) se quitaron del fix |
| ✔ `scripts/Hud/WeaponsHalo/weapon_*.png` (127) | fix62: **no van en el paquete**; ViMods.cs (`ViEsquina.HaloHacer`) las genera en el equipo del jugador desde sus `Hud/Weapons` la primera vez que muestra cada arma (caché local) | derivado local hecho por el propio jugador | — | No se distribuye | — |
| ⚠ `scripts/Hud/Perfil/*.svg` + `*.png` (6 + 6) | Redibujo a mano, fiel, de los íconos de perfil criminal de GTA 6 (© Rockstar Games), por decisión del autor (2026-12-06); se distribuyen como arte de fan con atribución; si Rockstar lo pide, se reemplazan por la variante propia guardada | — | — | — | — |
| ⚠ `mods/update/update.rpf` → `x64/data/tune/physicstasks.ymt` | «matt's Authentic Euphoria Overhaul» v1.1 (gta5-mods.com) | matt… (cuenta de gta5-mods: Bass Dragon) | La página dice **«DO NOT REDISTRIBUTE WITHOUT MY PERMISSION!!!»** (`euphoria/page.html`) | **No** | `instalar --euphoria RUTA` con el `.oiv` o el `physicstasks.ymt` que el jugador baja; se comprueba el SHA256 de la v1.1 (`4bbf332c…f98e`) |
| `mods/x64b.rpf`, `mods/update/update2.rpf`, `mods/update/update.rpf` | RPF del juego del jugador + parche | Rockstar Games | propiedad de Rockstar | **No** (y no hace falta) | El instalador los arma en el equipo del jugador desde **sus** RPF (o los que ya tenga en `mods/`), cambiando solo `global.gxt2` y `physicstasks.ymt` |
| `magic.dat` | CodeWalker (`CodeWalker.Core/Resources/magic.dat`, sha256 `dc35981f…0832`) | dexyfex | licencia de CodeWalker no verificada; contiene claves cifradas de Rockstar | **No** lo incluimos | El jugador lo baja (enlace en la guía); `lls.py claves` lo combina con la clave AES de su propio `GTA5.exe` |

Construir con `./construir.sh FIX --con-terceros` mete todo lo ⚠ dentro del zip: **solo para uso privado o con permiso**.

## 3. Requisitos que instala el jugador (no se redistribuyen)

| Requisito | Versión probada | Autor | Licencia | Dónde |
|---|---|---|---|---|
| GTA V **Legacy** | 1.0.3717.0 | Rockstar Games | comercial | Steam / Rockstar Launcher / Epic |
| Script Hook V + cargador ASI (`dinput8.dll`) | v3889.0 (1158.13) | Alexander Blade | `readme.txt`: «THIS ARCHIVE REDISTRIBUTION IS NOT ALLOWED» | http://www.dev-c.com/gtav/scripthookv/ |
| Script Hook V .NET | 3.7.0 nightly 211 | crosire, kagikn | zlib (`Licenses/LICENSE.txt`): redistribuible, pero se deja como requisito para que bajen la versión al día | https://github.com/scripthookvdotnet/scripthookvdotnet-nightly/releases |
| .NET Framework 4.8 y VC++ v14 | — | Microsoft | — | enlaces del README de SHVDN |
| OpenIV.asi (carpeta `mods/`) | el instalado en este equipo (versión no anotada) | equipo de OpenIV | propietario (no verificado en disco) | https://openiv.com/ |
| Python 3.8+ (solo textos/Euphoria/texturas) | 3.14 (Linux) | PSF | PSF | python.org / ya viene en Steam Deck y Linux |

## 4. Bloqueos para publicar (resumen)
1. ⚠ Solo las 127 armas de `Hud/Weapons` (GTA6Hud, FBICat) siguen siendo de terceros: el instalador las copia de la descarga del jugador (`--hud-gta6`). Desde fix62 los halos se generan en el equipo del jugador y el resto del HUD (35 texturas + 6 emblemas) es propio.
2. ⚠ Emblemas de perfil: redibujo fiel de los íconos de GTA 6 (Rockstar Games), incluidos por decisión del autor con atribución en README; hay una variante propia de respaldo.
3. ⚠ Euphoria: permiso de **matt…/Bass Dragon**; mientras tanto, cada jugador lo baja.
4. ⚠ Parche de textos es-CL: texto derivado de Rockstar (solo diferencias). Decisión del autor.
5. Licencia del código propio: **por decidir** (README).
6. Licencia de CodeWalker (algoritmo y hashes reutilizados): verificar en su repositorio antes de publicar.
