#!/usr/bin/env bash
# Build isolated official v4 source tree without touching any existing firmware.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/vendor/cc1101_v4"
PIN="a732dd0e52c48973fad57e4950a11d8e2f2d6820"
PATCHES="$ROOT/patches"

if [[ -e "$DEST" ]]; then
  echo "Refusing to overwrite existing source tree: $DEST" >&2
  exit 2
fi

mkdir -p "$ROOT/vendor"
git clone --quiet --config core.autocrlf=false https://github.com/SzczepanLeon/esphome-components.git "$DEST"
git -C "$DEST" checkout --quiet --detach "$PIN"
[[ "$(git -C "$DEST" rev-parse HEAD)" == "$PIN" ]] || {
  echo "Unexpected upstream revision" >&2
  exit 3
}

for name in \
  0001-safe-packet-decoder-and-cc1101-fifo.patch \
  0002-cc1101-long-frame-diagnostics.patch \
  0003-cc1101-stable-rxbytes.patch \
  0004-radio-diagnostics-and-key-redaction.patch \
  0005-experimental-fifo16-threshold.patch \
  0006-v4_4-clear-stale-irq.patch \
  0007-v4_5-initialize-isr-woken.patch \
  0008-v4_9-confirm-marcstate-eof.patch \
  0009-v4_9_1-esphome-compatibility.patch; do
  sed 's/\r$//' "$PATCHES/$name" | git -C "$DEST" apply --check -
  sed 's/\r$//' "$PATCHES/$name" | git -C "$DEST" apply -
done

git -C "$DEST" diff --check
RADIO="$DEST/components/wmbus_radio/transceiver_cc1101.cpp"
METER="$DEST/components/wmbus_meter/wmbus_meter.cpp"
grep -Fq 'this->write_register(CC1101_MDMCFG4, 0x5C);' "$RADIO"
! grep -Fq 'this->write_register(CC1101_MDMCFG4, 0x6C);' "$RADIO"
grep -Fq 'CC1101_FIFOTHR, 0x03' "$RADIO"
! grep -Fq 'CC1101_FIFOTHR, 0x07' "$RADIO"
grep -Fq 'SHWM v4.1 FIFO16 experiment' "$RADIO"
grep -Fq 'SHWM v4.9 MARCSTATE EOF confirmation' "$RADIO"
grep -Fq 'confirm_marcstate_eof(' "$RADIO"
grep -Fq 'inline bool confirm_marcstate_eof(' "$DEST/components/wmbus_radio/cc1101_fifo.h"
grep -Fq 'RF_DIAG bytes=' "$RADIO"
grep -Fq 'RX_DIAG cumulative' "$DEST/components/wmbus_radio/component.cpp"
grep -Fq 'SHWM v4.4 stale IRQ clear' "$DEST/components/wmbus_radio/component.cpp"
grep -Fq 'BaseType_t xHigherPriorityTaskWoken = pdFALSE;' "$DEST/components/wmbus_radio/component.cpp"
grep -Fq 'Key: [REDACTED]' "$METER"
! grep -Fq 'Key: %s' "$METER"

grep -Fq '#include "esphome/core/alloc_helpers.h"' "$DEST/components/wmbus_radio/packet.cpp"
for name in wmbus_radio wmbus_meter socket_transmitter; do
  grep -Fq '"synchronous": False' "$DEST/components/$name/__init__.py"
done

echo "CC1101 v4.9.1 ESPHome compatibility fix prepared: $DEST/components"
echo "Pinned upstream: $PIN"
echo "Radio BW: 325 kHz; RX FIFO threshold 16B; v4.5 ISR baseline and stale IRQ handling unchanged; confirmed terminal MARCSTATE only."
echo "Plaintext AES startup logging disabled. No YAML or firmware modified."
git -C "$DEST" diff --stat
