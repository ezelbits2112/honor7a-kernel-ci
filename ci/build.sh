#!/bin/bash
# Build Image.gz-dtb for Honor 7A Pro (AUM-L29, msm8937) with baked-in cmdline.
# Run from the helper repo root:  ./ci/build.sh "$PWD/kernel"
set -euo pipefail

KDIR="${1:?usage: ci/build.sh /path/to/kernel}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CMDLINE_FILE="$HERE/cmdline.txt"

cd "$KDIR"

# IMPORTANT: pass these on the make command line, NOT via export.
# The kernel Makefile does `CC = scripts/gcc-wrapper.py $(REAL_CC)` and
# `HOSTCFLAGS = ...`, which override environment variables. Command-line
# assignments win, and using them bypasses the python2 gcc-wrapper.py.
MAKE_VARS=(
  ARCH=arm64
  CROSS_COMPILE=aarch64-linux-gnu-
  HOSTCC=gcc-12
  HOSTCXX=g++-12
  CC=aarch64-linux-gnu-gcc-12
  "HOSTCFLAGS=-Wall -Wmissing-prototypes -Wstrict-prototypes -O2 -fomit-frame-pointer -std=gnu89 -fcommon"
)

echo ">>> defconfig"
make O=out "${MAKE_VARS[@]}" merge_msm8937_64_defconfig

CMDLINE="$(tr -d '\n' < "$CMDLINE_FILE")"
echo ">>> baking cmdline (${#CMDLINE} chars)"
# NOTE: scripts/config uses sed with '/', which breaks on cmdline containing
# slashes (e.g. androidboot.localproppath=hw/ru). Edit .config with Python.
CMDLINE="$CMDLINE" python3 - <<'PY'
import os, re
p = "out/.config"
s = open(p).read()
cmd = os.environ["CMDLINE"].replace("\\", "\\\\").replace('"', '\\"')
s, n = re.subn(r'^CONFIG_CMDLINE=.*$', lambda m: 'CONFIG_CMDLINE="%s"' % cmd, s, flags=re.M)
if n == 0:
    s += '\nCONFIG_CMDLINE="%s"\n' % cmd
s = re.sub(r'^# CONFIG_CMDLINE_FORCE is not set$', 'CONFIG_CMDLINE_FORCE=y', s, flags=re.M)
if not re.search(r'^CONFIG_CMDLINE_FORCE=y$', s, flags=re.M):
    s += '\nCONFIG_CMDLINE_FORCE=y\n'
open(p, "w").write(s)
PY

echo ">>> olddefconfig"
make O=out "${MAKE_VARS[@]}" olddefconfig

# sanity: make sure our values survived olddefconfig
grep -q '^CONFIG_CMDLINE_FORCE=y' out/.config || { echo "FATAL: CONFIG_CMDLINE_FORCE lost"; exit 1; }

echo ">>> build"
make O=out "${MAKE_VARS[@]}" -j"$(nproc)" KCFLAGS="-Wno-error" Image.gz-dtb

echo ">>> done"
ls -l out/arch/arm64/boot/Image.gz-dtb
