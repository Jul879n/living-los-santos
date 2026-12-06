# Living Los Santos: quick install (English)

Full guide (Spanish): [GUIA-INSTALACION.md](GUIA-INSTALACION.md).

**Only for GTA V Legacy 1.0.3717.0** (not Enhanced, not Online). Install with the game closed. The installer downloads nothing.

## Requirements (in the folder with `GTA5.exe`)
- Script Hook V v3889.0 + `dinput8.dll` — http://www.dev-c.com/gtav/scripthookv/
- Script Hook V .NET **3.7.0 nightly** (tested: nightly 211) — https://github.com/scripthookvdotnet/scripthookvdotnet-nightly/releases (use its `ScriptHookVDotNet.ini`, `ScriptsLocation="scripts"`)
- `OpenIV.asi` and a `mods` folder (for the Spanish text patch and Euphoria) — https://openiv.com/
- Python 3.8+ (for text patch, Euphoria and HUD textures; preinstalled on Linux/Steam Deck)
- Optional: CodeWalker `magic.dat` (to read your encrypted RPFs), matt's Euphoria Overhaul v1.1 `.oiv`, GTA VI-Inspired HUD 2.8.2 `.oiv` (textures only; do **not** install the HUD)

## Install
- Windows (PowerShell 5.1+, **untested**): `powershell -ExecutionPolicy Bypass -File .\instalar.ps1 -Simular -Magic C:\path\magic.dat`, then run again without `-Simular`. Options: `-Juego`, `-Euphoria`, `-HudGta6`, `-SinTextos`, `-SinEuphoria`, `-Forzar`.
- Linux / Steam Deck / Proton / Heroic: `./instalar.sh --simular --magic ~/Downloads/magic.dat`, then without `--simular`. Options: `--juego`, `--euphoria`, `--hud-gta6`, `--sin-textos`, `--sin-euphoria`, `--forzar`.
- Proton/Wine: set `WINEDLLOVERRIDES=dinput8=n,b` (Heroic: environment variables; Steam: launch options `WINEDLLOVERRIDES="dinput8=n,b" %command%`, untested).

The installer checks the build and requirements, backs up everything it replaces to `LivingLosSantos-respaldo/<date>/`,
copies `scripts/`, patches only the Spanish (Mexico) `global.gxt2` (and optionally `physicstasks.ymt`) into copies under
`mods/` (original game files are never modified) and verifies everything with SHA256.

## In game
Set the language to **Spanish (Mexico)** (the test machine uses `-rglLanguage=es-MX` in `commandline.txt`). Xbox controller
recommended (keyboard works; key names are shown). In-game guide: hold D-pad left (case file), then press Y (TAB on keyboard).

## Uninstall
`./desinstalar.sh --juego "/path/Grand Theft Auto V"` or `.\desinstalar.ps1 -Juego "C:\...\Grand Theft Auto V"` restores the latest backup.

Not compatible with GTA6Hud / ViExtras or other police / wanted-level / pedestrian-AI mods.
