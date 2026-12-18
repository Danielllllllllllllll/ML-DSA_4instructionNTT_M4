#!/usr/bin/env python3
# Code size of the transforms (Table 5) from the object file of ntt.S:
#   function = bytes of its instructions (from arm-none-eabi-objdump),
#              without the literal-pool words (.word) after it,
#   table    = symbol size of the twiddle table (arm-none-eabi-nm -S),
#   total    = .text + .rodata (arm-none-eabi-size -A).
#
# usage (in the repository root): python3 scripts/code_size.py obj/crypto_sign/ml-dsa-44/<impl>/ntt.S.o
import re
import subprocess
import sys

NAMES = {"pqcrystals_dilithium_ntt": "NTT code",
         "pqcrystals_dilithium_layer12_noreduce_ntt": "NTT code (small input)",
         "pqcrystals_dilithium_invntt_tomont": "INTT code",
         "zetas_new332": "NTT table",
         "Omegas_233": "NTT table",
         "zetas_new332inv": "INTT table",
         "Omegas_332inv": "INTT table"}


def run(*cmd):
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


obj = sys.argv[1]
size = {}
func = None
for line in run("arm-none-eabi-objdump", "-d", "-j", ".text", obj).splitlines():
    m = re.match(r"^[0-9a-f]+ <(\S+)>:$", line)
    if m:
        func = m.group(1)
        continue
    m = re.match(r"^\s*[0-9a-f]+:\t([0-9a-f ]+)\t(\S+)", line)
    if m and func in NAMES and m.group(2) != ".word":
        size[func] = size.get(func, 0) + len(m.group(1).replace(" ", "")) // 2
for line in run("arm-none-eabi-nm", "-S", obj).splitlines():
    f = line.split()
    if len(f) == 4 and f[3] in NAMES:
        size[f[3]] = int(f[1], 16)
sec = {}
for line in run("arm-none-eabi-size", "-A", obj).splitlines():
    f = line.split()
    if len(f) >= 2 and f[0] in (".text", ".rodata"):
        sec[f[0]] = int(f[1])
for label in dict.fromkeys(NAMES.values()):
    v = [size[s] for s, l in NAMES.items() if l == label and s in size]
    print(f"{label:24s} {v[0] if v else '--':>6}")
print(f"{'Total (.text + .rodata)':24s} {sec['.text'] + sec['.rodata']:>6}")
