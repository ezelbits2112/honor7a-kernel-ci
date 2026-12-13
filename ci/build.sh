#!/bin/bash
# Build Image.gz-dtb for Honor 7A Pro (AUM-L29, msm8937) with baked-in cmdline.
# Usage: ./ci/build.sh /abs/path/to/kernel   (run from the helper repo root)
set -euo pipefail

KDIR="${1:?usage: ci/build.sh /path/to/kernel}"
HERE="$(cd "$(dirname "$0")" && pwd)"
CMDLINE_FILE="$HERE/cmdline.txt"

cd "$KDIR"

export ARCH=arm64
export CROSS_COMPILE=aarch64-linux-gnu-
export HOSTCC=gcc-12
export HOSTCXX=g++-12
export CC=aarch64-linux-gnu-gcc-12
export HOSTCFLAGS="-Wall -Wmissing-prototypes -Wstrict-prototypes -O2 -fomit-frame-pointer -std=gnu89 -fcommon"

echo ">>> defconfig"
make O=out merge_msm8937_64_defconfig

CMDLINE="$(tr -d '\n' < "$CMDLINE_FILE")"
echo ">>> baking cmdline (${#CMDLINE} chars)"
./scripts/config --file out/.config --set-str CONFIG_CMDLINE "$CMDLINE"
./scripts/config --file out/.config --enable CONFIG_CMDLINE_FORCE

echo ">>> olddefconfig"
make O=out olddefconfig

# sanity: make sure our values survived olddefconfig
grep -q '^CONFIG_CMDLINE_FORCE=y' out/.config || { echo "FATAL: CONFIG_CMDLINE_FORCE lost"; exit 1; }

echo ">>> build"
make O=out -j"$(nproc)" KCFLAGS="-Wno-error" Image.gz-dtb

echo ">>> done"
ls -l out/arch/arm64/boot/Image.gz-dtb
