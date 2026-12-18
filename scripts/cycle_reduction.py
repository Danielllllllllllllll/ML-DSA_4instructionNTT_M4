#!/usr/bin/env python3
# Cycle reduction of m4f_4ins_ntt against m4f (Table 4): 1 - average(m4f_4ins_ntt) / average(m4f),
# from the speed results in benchmarks/ read with pqm4's Converter (as convert_benchmarks.py does).
# Run it in the repository root, like convert_benchmarks.py.
import os
import statistics
import sys
sys.path.insert(0, os.getcwd())
from mupq import mupq


class Reader(mupq.Converter):
    def _formatData(self, *args):  # read only, print nothing
        pass


data = Reader()._processPrimitives("benchmarks/speed/crypto_sign/", "speed", "crypto_sign")
for scheme, impls in data.items():
    base, ours = impls["m4f"], impls["m4f_4ins_ntt"]
    print(scheme + ": " + ", ".join(
        f"{op} {(1 - statistics.mean(m[i] for m in ours) / statistics.mean(m[i] for m in base)) * 100:.2f}%"
        for i, op in enumerate(["keypair", "sign", "verify"])))
