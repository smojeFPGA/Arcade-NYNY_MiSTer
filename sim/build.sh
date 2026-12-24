#!/bin/bash
# usage: build.sh outdir   (needs verilator_bin and g++/make in PATH, VERILATOR_ROOT set)
set -e
cd "$(dirname "$0")/.."
R="$(cygpath -m "$PWD" 2>/dev/null || pwd)"   # absolute paths: make runs inside outdir
O="$1"; mkdir -p "$O"
MAKE=$(command -v make || command -v mingw32-make)
verilator_bin --cc --exe --top-module nyny -O3 --x-assign 0 --x-initial 0 --timescale-override 1ns/1ns \
  -Wno-fatal -Wno-WIDTH -Wno-lint -Wno-USEBEFOREDECL --Mdir "$O" -CFLAGS "-O2" \
  $R/sim/public.vlt $R/rtl/nyny.v $R/rtl/nyny_video.v $R/rtl/nyny_sound.v $R/rtl/crtc6845.v $R/rtl/dpram.v \
  $R/rtl/pia6821/pia6821.sv $R/rtl/m6809sv/m6809sv_core.sv $R/rtl/m6809sv/m6809sv.sv \
  $R/rtl/m6800sv/m6800sv_seq_6800.sv $R/rtl/m6800sv/m6800sv_seq_6801.sv $R/rtl/m6800sv/m6800sv_seq_6301.sv \
  $R/rtl/m6800sv/m6800sv_core.sv $R/rtl/m6800sv/m6800sv_mcu.sv $R/rtl/m6800sv/m6800sv.sv \
  $R/rtl/jt49/jt49_bus.v $R/rtl/jt49/jt49.v $R/rtl/jt49/jt49_cen.v $R/rtl/jt49/jt49_div.v $R/rtl/jt49/jt49_noise.v $R/rtl/jt49/jt49_eg.v $R/rtl/jt49/jt49_exp.v \
  $R/sim/tb.cpp
# llvm-mingw has no libatomic: give the linker an empty one
[ "$(g++ -print-file-name=libatomic.a)" = libatomic.a ] && ar rcs "$O/libatomic.a"
"$MAKE" -s -C "$O" -f Vnyny.mk -j 12 Vnyny OPT_FAST="-O3 -march=native" OPT_SLOW=-O1 OPT_GLOBAL=-O2 LDFLAGS="-static -L."
