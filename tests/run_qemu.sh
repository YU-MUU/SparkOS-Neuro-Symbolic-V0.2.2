#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if ! qemu-system-aarch64 -M help | grep -q '^raspi3b '; then
  echo "QEMU does not provide the raspi3b machine" >&2
  exit 1
fi

check_board() {
  local board="$1" tag="$2" machine log s
  case "$board" in
    virt) machine="-M virt -cpu cortex-a57 -m 256" ;;
    rpi3) machine="-M raspi3b -m 1024" ;;
    *) echo "unknown board: $board"; exit 1 ;;
  esac
  log="build/$board/serial.log"
  echo "== $board"
  timeout 8 qemu-system-aarch64 $machine -nographic -nic none \
      -kernel "build/$board/sparkos.elf" > "$log" 2>&1 || true
  for s in "SparkOS V2 [$tag]" "NS GRID reached=1" "NS JUDGE A=" \
           "S4-X REAFF=1 REFUSED=1 CYCLE=1" "V2 VAR cluster=6" \
           "V2 IDENT KEQ=1" "V2 METHODS avail=2/3"; do
    if ! grep -qF "$s" "$log"; then
      echo "missing on $board: $s"
      cat "$log"
      exit 1
    fi
  done
  tail -3 "$log"
}

make BOARD=virt all >/dev/null
make BOARD=rpi3 all >/dev/null
check_board virt virt
check_board rpi3 rpi3
bash tests/check_pure.sh
