# Living Los Santos (LLS)

[English below](#english)

Mod de un solo script para **GTA V Legacy 1.0.3717.0** que hace que Los Santos se sienta viva: peatones con memoria y
prejuicios, policía que solo llega si alguien ve el delito, delitos nuevos para el jugador, daño visible y textos del juego
corregidos al español de Chile. Todo corre en un solo `ViMods.cs` (Script Hook V .NET 3.7, sin hilo propio) pensado para
rendir como el juego original (meta: ≥ 30 fps sostenidos, sin tirones).

## Capturas

Capturas reales del juego a 3072×1920 (Michael, fix64).

| | |
|---|---|
| ![HUD: estrellas, perfil, lo que sabe la policía, dinero y arma](capturas/01-hud-esquina.webp) | ![Expediente del jugador con acciones abajo](capturas/02-expediente.webp) |
| HUD: estrellas, perfil criminal, lo que sabe la policía, dinero y munición | Expediente: perfil, recompensa y estadísticas |
| ![Guía en el juego](capturas/04-guia-inicio.webp) | ![Guía: bancos y joyería](capturas/03-guia.webp) |
| Guía en el juego (cámara lenta mientras la lees) | Cada tema con sus controles de mando y teclado |
| ![Asalto a un Fleeca con panel y acciones](capturas/05-golpe-banco.webp) | ![Aviso de cambio de perfil criminal](capturas/08-perfil-aviso.webp) |
| Golpe a un Fleeca: panel de alarma y acciones | Aviso de cambio de perfil criminal |
| ![Zona vigilada en el mapa](capturas/09-zona-vigilada.webp) | ![Calle de Los Santos](capturas/06-ciudad.webp) |
| Zona vigilada tras perder la búsqueda | La ciudad, de día |

![Píldoras de acción a 1:1](capturas/07-pildoras-1a1.webp)

## Qué hace

- **Policía por testigos**: un peatón que ve el delito llama; hay demora, despacho, llegada y zona de búsqueda. Sin testigos, no hay estrellas. Avisos de «alguien llama a la policía» y recuadro de búsqueda.
- **Memoria policial**: la policía recuerda tu ropa, tu vehículo y tu delito; cambiar de ropa o de auto ayuda. Zona vigilada después de una búsqueda.
- **Coima (~10 % de los agentes)** con castigo si sale mal, y memoria de qué oficial aceptó.
- **Peatones con conducta**: se burlan, cierran el paso, siguen, se entrometen; reaccionan a atropellos y choques. Prejuicios (clasismo, perfilamiento) entre peatones y hacia ti.
- **Ciudad viva**: rutinas por hora, bocinazos, choques con grúa y ambulancia, peleas de bar, artistas callejeros, protestas, vendedores; zonas rojas y vida de calle; redadas y guerra de pandillas; lugares custodiados y territorios.
- **Delitos del jugador**: asaltar peatones y tiendas, rehenes, joyería y bancos, cámaras, expediente y recompensa.
- **Daño visible**: cojera, brazo herido y moretones que duran después del hospital.
- **HUD de policía**: estrellas propias, íconos de qué te delata (ropa, cara, vehículo, arma, cámaras), perfil criminal y avisos de acción con botones de mando Xbox (o la tecla, con teclado).
- **Español de Chile**: 3012 textos del juego corregidos (tú en vez de usted, sistema métrico, vocabulario chileno neutro), aplicados como parche sobre tu propio juego.
- **Físicas Euphoria** (opcional, de matt…; lo bajas tú): caídas, golpes y choques más realistas; correr y caminar quedan originales.
- **Guía en el juego**: mantén la cruceta izquierda (expediente) y presiona Y (TAB con teclado).
- Opciones en `scripts/ViIA.ini` y en el menú del juego; se apaga entero con `scripts/ViIA.off`.

Detalle técnico y pruebas: `CAMBIOS.md` de cada fix (fix44–fix59) y `CATALOGO-FUNCIONES.md` en el repositorio de trabajo.
Instalación: [GUIA-INSTALACION.md](GUIA-INSTALACION.md). Qué contiene el paquete y con qué permisos: [INVENTARIO.md](INVENTARIO.md).

## Créditos

- Código, configuración, parche de textos es-CL e instaladores: autor de Living Los Santos.
- Herramientas RPF/NG basadas en el trabajo público de **CodeWalker** (dexyfex): algoritmo de claves y hashes publicados.
- **Lib.Harmony** 2.4.3 (Andreas Pardeike, MIT).
- **Script Hook V** (Alexander Blade) y **Script Hook V .NET** (crosire, kagikn): requisitos.
- **matt… (Bass Dragon)**: «matt's Authentic Euphoria Overhaul» (no incluido; se baja de su página).
- **FBICat** y **Geckomacabre**: GTA VI-Inspired HUD, de donde vienen las texturas de estrellas, armas y botones (no incluidas sin permiso).
- Rockstar Games: GTA V, sus textos base y el arte de GTA 6 en el que se basan los emblemas de perfil.

## Licencia

El código y el arte propios de Living Los Santos (`ViMods.cs`, `ViIA.ini`, `ViDelitos.sitios`, arte en `Hud/` marcado como propio en INVENTARIO.md, herramientas, instaladores y documentos) se publican bajo la **PolyForm Noncommercial 1.0.0** (`LICENSE.md`): puedes usarlo, modificarlo y compartirlo **sin fines comerciales**.

**Autoría obligatoria:** si usas, modificas o redistribuyes este mod o partes de él (incluidos videos, reseñas y otros packs), **menciona a Jul879n como autor y enlaza este repositorio** (ver `NOTICE`, que debe acompañar toda copia). El material de terceros conserva su propia licencia (ver INVENTARIO.md).

---

## English

Screenshots: see [Capturas](#capturas) above (in-game, 3072×1920).

A single-script mod for **GTA V Legacy 1.0.3717.0** that makes Los Santos feel alive: pedestrians with memory and
prejudice, police that only come when someone witnesses the crime, new player crimes, visible injuries, and the game's
Spanish text corrected to Chilean Spanish. Everything runs in one `ViMods.cs` (Script Hook V .NET 3.7, no own thread),
built to perform like the base game (target: ≥ 30 fps sustained, no stutter).

**Features**: witness-based police (call, delay, dispatch, arrival, search area; no witness, no stars) · police memory of
your clothes, vehicle and crime · bribery (~10 % of officers) with consequences · pedestrian behaviours (taunting,
blocking, following, meddling, reactions to hit-and-runs and crashes) and social prejudice · living city (daily
routines, honking, tow trucks and ambulances at crashes, bar fights, street performers, protests, vendors, red zones,
raids, gang wars, guarded places and territories) · player crimes (mugging, store and bank robberies, jewellery store,
hostages, cameras, rap sheet and bounty) · visible damage (limp, injured arm, bruises) · police HUD with own stars,
"what gives you away" icons, criminal profile and Xbox button prompts (keys on keyboard) · 3,012 corrected Spanish
(es-CL) game strings applied as a patch to your own game files · optional Euphoria physics (matt's, download it
yourself) · in-game guide (hold D-pad left, then Y / TAB) · settings in `scripts/ViIA.ini`; disable with `scripts/ViIA.off`.

Install: see [INSTALL.md](INSTALL.md). Package contents and permissions: [INVENTARIO.md](INVENTARIO.md) (Spanish).

**Credits**: see the Spanish section above (CodeWalker, Lib.Harmony, Script Hook V, Script Hook V .NET, matt…/Bass Dragon,
FBICat and Geckomacabre, Rockstar Games).

**License:** original code and art are released under **PolyForm Noncommercial 1.0.0** (`LICENSE.md`): use, modify and share for non-commercial purposes. **Attribution required:** credit **Jul879n** and link this repository whenever you use, modify or redistribute it (see `NOTICE`). Third-party material keeps its own license.
