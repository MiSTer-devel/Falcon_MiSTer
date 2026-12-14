#!/bin/bash
# mkdisk.sh OUT.img: a 16 MB SCSI disk, one GEM partition (not bootable: EmuTOS's own driver),
# C:\AUTO\TTDMA.PRG and C:\TEST.BIN
set -e
OUT=${1:-ttdma.img}; D=$(dirname "$0")
TOT=32768; ST=64; N=$((TOT-ST))
python3 - "$OUT" $TOT $ST $N <<'PY'
import sys, struct
out, tot, st, n = sys.argv[1], *map(int, sys.argv[2:])
img = bytearray(tot * 512)
r = bytearray(512)
struct.pack_into('>I', r, 0x1C2, tot)                          # hd_siz
r[0x1C6:0x1C6+12] = bytes([0x01]) + b'GEM' + struct.pack('>II', st, n)   # flag: exists, not boot
# no $1234 checksum: the root sector has no boot code to run
img[0:512] = r
open(out, 'wb').write(img)
PY
mformat -i "$OUT@@$((ST*512))" -a -M 512 -c 2 -T $N -r 8 -h 16 -s 32 -v TTDMA ::
mmd -i "$OUT@@$((ST*512))" ::/AUTO
mcopy -i "$OUT@@$((ST*512))" "$D/TTDMA.PRG" ::/AUTO/TTDMA.PRG
mcopy -i "$OUT@@$((ST*512))" "$D/TEST.BIN" ::/TEST.BIN
mdir -i "$OUT@@$((ST*512))" -/ ::
