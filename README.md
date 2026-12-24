# New York! New York! hardware for MiSTer

[Español](README.es.md)

FPGA core for the Sigma Enterprises board shared by:

| Game | MAME set | ROMs needed |
|---|---|---|
| New York! New York! (1980) | `nyny` | `nyny.zip` |
| New York! New York! (Gottlieb) | `nynyg` | `nynyg.zip` + `nyny.zip` |
| Waga Seishun no Arcadia (1982) | `warcadia` | `warcadia.zip` + `nyny.zip` |

ROMs are not included.

## Status

All three sets run on a real MiSTer over HDMI. **Analog / CRT output is untested**: reports are welcome.

Developed by smojeFPGA with AI assistance (Claude) and checked against MAME in simulation.

## Installation

- `releases/Arcade-NYNY_YYYYMMDD.rbf` -> `_Arcade/cores/NYNY.rbf`
- `releases/*.mra` -> `_Arcade/` (and `releases/_alternatives` -> `_Arcade/_alternatives`)
- ROM zips -> `games/mame/`

The screen stays black for about four seconds at power-up while the board runs its start-up routine.

## Controls

| | Gamepad | Keyboard |
|---|---|---|
| Move | left / right | arrows |
| Fire | A | left Ctrl / space |
| Coin | Select | 5 |
| 1 / 2 players | Start / R | 1 / 2 |
| Pause | L | P |
| Service coin / Test / Crosshatch | unassigned | 9 / F2 / F1 |

In Cocktail mode player 2 uses the second gamepad (keyboard: D, G, A).

## Options

- **Music volume** (Normal / Low): lowers the music only; effects and voices are unchanged. Default: Normal.

## Hardware

- 6809 main CPU, two 6802 sound CPUs, three AY-3-8910 and an 8-bit DAC
- HD46505 (6845) CRTC, two 256x224 one-bit planes with 8 colours, LFSR star field
- Clocks: 22.4 MHz (system) and 44.8 MHz (video), multiples of the 11.2 MHz crystal
- No SDRAM needed

## Building

Open `Arcade-NYNY.qpf` in Quartus 17.0.x and run *Start Compilation*.
`sim/` holds the Verilator bench used to compare the core with MAME.

## Known differences

- The 6809 clock (5.6 MHz) is MAME's estimate; on the board it comes from an analog circuit.
- The possible filters on channel A of the first AY-3-8910 are not emulated (nor are they in MAME).
- The games program VSYNC inside the visible picture. The core delays it by 16 lines and
  shortens it to 4 so that the MiSTer scaler and CRTs can accept it.

## Credits and licences

- Hardware documented by MAME's `sigma/nyny.cpp` (Darren Olafson, Zsolt Vasvari)
- `rtl/m6809sv`, `rtl/m6800sv`, `rtl/pia6821`: Rodimus, BSD-3-Clause
- `rtl/jt49`: Jose Tejada, GPL-3.0
- `rtl/nvram.v`: Jim Gregory, GPL-3.0-or-later
- `sys/`: MiSTer framework

The project is distributed under GPL-3.0 (see `LICENSE`).
