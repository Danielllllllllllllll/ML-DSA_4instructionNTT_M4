#!/usr/bin/env python3
# Flash one firmware (.hex) to the NUCLEO-L4R5ZI with OpenOCD and print its
# output up to the final '#', using pqm4's own OpenOCD platform class.
#
# usage (in the repository root): python3 scripts/run_hex.py <tty> <file.hex>
#   RUN_TIMEOUT=<seconds> (default 60) limits how long the output is read.
import os
import sys

PQM4 = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tty, hexfile = sys.argv[1], os.path.abspath(sys.argv[2])
os.chdir(PQM4)
sys.path.insert(0, PQM4)

from mupq import platforms  # noqa: E402

p = platforms.OpenOCD("st_nucleo_l4r5.cfg", tty,
                      timeout=int(os.getenv("RUN_TIMEOUT", "60")))
with p:
    print(p.run(hexfile))
