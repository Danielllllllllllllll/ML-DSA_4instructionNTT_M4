#!/usr/bin/env python3
# Run one mps2-an386 firmware (.bin) in QEMU and print its output up to the
# final '#', using pqm4's own Qemu platform class (QEMU itself does not exit).
#
# usage (in the repository root): python3 scripts/run_qemu.py <file.bin>
import os
import sys

PQM4 = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
binfile = os.path.abspath(sys.argv[1])
os.chdir(PQM4)
sys.path.insert(0, PQM4)

from mupq import platforms  # noqa: E402

with platforms.Qemu("qemu-system-arm", "mps2-an386") as p:
    print(p.run(binfile))
