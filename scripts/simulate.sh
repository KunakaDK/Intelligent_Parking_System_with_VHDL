#!/usr/bin/env bash
# Compile and simulate every testbench with GHDL (VHDL-2008).
# The integration testbench is self-checking and ends on its own; the module
# testbenches run for a fixed time. Any assertion of severity error or worse
# makes the script fail.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

run() {
  local name="$1" top="$2" stop="$3"
  shift 3
  local dir="$WORK/$name"
  mkdir -p "$dir"
  echo "== $name"
  (
    cd "$dir"
    ghdl -a --std=08 "$@"
    ghdl -e --std=08 "$top"
    if [[ "$stop" == "none" ]]; then
      ghdl -r --std=08 "$top" --assert-level=error
    else
      ghdl -r --std=08 "$top" --assert-level=error --stop-time="$stop"
    fi
  )
}

run integration tb_top_parking none \
  "$ROOT"/rtl/compteur_places.vhd "$ROOT"/rtl/controle_barriere.vhd \
  "$ROOT"/rtl/sevenseg_counter.vhd "$ROOT"/rtl/top_parking.vhd "$ROOT"/tb/tb_top_parking.vhd

run barrier tb_controle_barriere 50ms \
  "$ROOT"/modules/barrier/controle_barriere.vhd "$ROOT"/modules/barrier/tb_controle_barriere.vhd

run display tb_sevenseg_ctrl 50ms \
  "$ROOT"/modules/display/bcd_to_7seg.vhd "$ROOT"/modules/display/sevenseg_ctrl.vhd \
  "$ROOT"/modules/display/tb_sevenseg_ctrl.vhd

echo "All simulations completed."
