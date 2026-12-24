# New York! New York! hardware for MiSTer

[English](README.md)

Core de la placa de Sigma Enterprises que comparten:

| Juego | Set de MAME | ROMs necesarias |
|---|---|---|
| New York! New York! (1980) | `nyny` | `nyny.zip` |
| New York! New York! (Gottlieb) | `nynyg` | `nynyg.zip` + `nyny.zip` |
| Waga Seishun no Arcadia (1982) | `warcadia` | `warcadia.zip` + `nyny.zip` |

## Capturas

| New York! New York! | Waga Seishun no Arcadia |
|---|---|
| <img src="docs/nyny_title.png" width="224" alt="New York! New York!"> <img src="docs/nyny_game.png" width="224" alt="New York! New York!"> | <img src="docs/warcadia_title.png" width="224" alt="Waga Seishun no Arcadia"> <img src="docs/warcadia_game.png" width="224" alt="Waga Seishun no Arcadia"> |

Generadas por este core en simulación.

## Estado

Probado en una MiSTer real por HDMI con los tres sets (`nyny`, `nynyg` y `warcadia`). Sin probar: salida CRT.

## Compilar

Con Quartus 17.0.x (Lite sirve), abre `Arcade-NYNY.qpf` y lanza *Start Compilation*.
El resultado es `output_files/Arcade-NYNY.rbf`.

## Instalar en la SD de MiSTer

- `releases/Arcade-NYNY_AAAAMMDD.rbf` -> `_Arcade/cores/NYNY.rbf`
- `releases/*.mra` -> `_Arcade/` (y `releases/_alternatives` -> `_Arcade/_alternatives`)
- Los zip de ROMs -> `games/mame/`

Las ROMs no se incluyen en este proyecto.

## Controles

| | Mando | Teclado |
|---|---|---|
| Mover | izquierda / derecha | flechas |
| Disparo | A | Ctrl izq. / espacio |
| Moneda | Select | 5 |
| 1 / 2 jugadores | Start / R | 1 / 2 |
| Pausa | L | P |
| Moneda de servicio / Test / Rejilla | sin asignar | 9 / F2 / F1 |

En modo Cocktail el jugador 2 usa el segundo mando (teclado: D, G, A).

## Opciones

- **Music volume** (Normal / Low): baja solo la música; los efectos y las voces no cambian. Por defecto: Normal.

## Estructura

- `Arcade-NYNY.sv`: integración con MiSTer (OSD, mandos, rotación, NVRAM)
- `rtl/nyny.v`: CPU principal 6809, mapa de memoria, PIAs, 74LS123
- `rtl/nyny_video.v`, `rtl/crtc6845.v`: bitmaps, color, estrellas y CRTC
- `rtl/nyny_sound.v`: dos 6802, tres AY-3-8910 y DAC
- `sim/`: banco de pruebas con Verilator

Relojes: 22,4 MHz (sistema) y 44,8 MHz (vídeo), múltiplos del cristal de 11,2 MHz.

## Diferencias conocidas y dudas

- El reloj del 6809 (5,6 MHz) es la estimación de MAME; en la placa sale de un circuito analógico.
- No se emulan los posibles filtros del canal A del primer AY-3-8910 (tampoco MAME).
- El juego programa el VSYNC dentro de la imagen visible. El core lo retrasa 16 líneas y
  lo acorta a 4 para que el escalador de MiSTer y los CRT lo acepten.

Desarrollado por smojeFPGA con ayuda de IA (Claude) y comprobado contra MAME en simulación.

## Créditos y licencias

- Hardware documentado por el driver `sigma/nyny.cpp` de MAME (Darren Olafson, Zsolt Vasvari)
- `rtl/m6809sv`, `rtl/m6800sv`, `rtl/pia6821`: Rodimus, BSD-3-Clause
- `rtl/jt49`: Jose Tejada, GPL-3.0
- `rtl/nvram.v`: Jim Gregory, GPL-3.0-or-later
- `sys/`: framework de MiSTer

El conjunto se distribuye bajo GPL-3.0 (ver `LICENSE`).
