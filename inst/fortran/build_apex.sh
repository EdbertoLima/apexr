#!/bin/bash
# Build APEX1501 natively with gfortran (macOS arm64/x86_64, Linux).
#
# usage: build_apex.sh <official APEX1501 source zip> [output dir] [gfortran patch]
#   e.g. build_apex.sh apex1501-20231127-with_sourcecode.zip ~/bin apex1501_gfortran.patch
#
# The official source is distributed by Texas A&M AgriLife / USDA-ARS
# (https://epicapex.tamu.edu) on request. It is not bundled with apexr. This script unpacks it,
# optionally applies a patch for constructs that only Intel Fortran accepts (the patch quotes
# lines of the APEX source and is therefore not distributed here; ask the package author, or
# fix the compiler errors yourself), and compiles. Result: <output dir>/apex1501
set -euo pipefail
ZIP=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
OUT=${2:-$PWD}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
OPT=${OPT:--O2}
command -v gfortran >/dev/null || { echo "gfortran not found (macOS: brew install gcc)"; exit 1; }

WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
unzip -q "$ZIP" '*/src/*' -d "$WORK"
SRC=$(dirname "$(find "$WORK" -name MAIN_1501.f90 | head -1)")
PATCH=${3:-${APEX_PATCH:-}}
if [ -n "$PATCH" ]; then
  PATCH=$(cd "$(dirname "$PATCH")" && pwd)/$(basename "$PATCH")
  ( cd "$SRC" && patch -s -p3 < "$PATCH" )
else
  echo "no patch given: compiling the unmodified source (gfortran may stop on Intel-only constructs)"
fi

if [ "$(uname)" = Darwin ]; then
  export MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-15.0}
  export SDKROOT=$(xcrun --show-sdk-path)
fi
FL="$OPT -g -fbacktrace -ffree-line-length-none -fno-range-check -std=legacy \
-fallow-argument-mismatch -fno-automatic -finit-local-zero -ffpe-summary=none -w"
BUILD="$WORK/build"; mkdir -p "$BUILD"; cd "$BUILD"
MODS="modparm.f90 HPERC2_INIT.f90 HPERC2_LIB.F90 EWER2_LIB.f90"
for m in $MODS; do gfortran $FL -c "$SRC/$m"; done
for f in "$SRC"/*.f90 "$SRC"/*.F90; do
  case " $MODS " in *" $(basename "$f") "*) continue;; esac
  gfortran $FL -c "$f"
done
gfortran -o "$OUT/apex1501" *.o
echo "built $OUT/apex1501"
