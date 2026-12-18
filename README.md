# Faster ML-DSA NTT on ARM Cortex-M4

This repository provides faster implementation of 32-bit NTTs and INTTs of ML-DSA (FIPS 204) on the Cortex-M4.
All results are measured on the NUCLEO-L4R5ZI board (STM32L4R5ZI).
The code is based on [mupq/pqm4](https://github.com/mupq/pqm4) (commit `0dd10ee`).
Our baseline is the `m4f` implementation of ML-DSA in pqm4,
whose small NTT modulo 769 (`smallntt_769.S`) is from [UIC-ESLAS/Dilithium-Multi-Moduli](https://github.com/UIC-ESLAS/Dilithium-Multi-Moduli).

## Clone the repository

```bash
git clone --recurse-submodules https://github.com/Danielllllllllllllll/ML-DSA_4instructionNTT_M4.git
```

## Setup/Installation

This section is adapted from [pqm4](https://github.com/mupq/pqm4)'s README.
The testing and benchmarking framework targets the following platforms:

* `nucleo-l4r5zi` (default): The [NUCLEO-L4R5ZI board](https://www.st.com/en/evaluation-tools/nucleo-l4r5zi.html)
  featuring 2MB of Flash and 640KB of RAM. This board does not require a
  separate USB serial interface converter.
* `mps2-an386`: The ARM MPS2(+) FPGA prototyping board when used with the
  ARM-Cortex M4 bitstream (see [ARM AN386](https://developer.arm.com/documentation/dai0386/c)).
  This board can also be simulated with the QEMU 5.2 simulator (the cycle counts are,
  however, meaningless in this case).

### Installing the ARM toolchain
The build system assumes that you have the [arm-none-eabi toolchain](https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads) installed.
All benchmarks in the paper are performed using Arm GNU Toolchain 12.2 (`arm-none-eabi-gcc` 12.2.1).
On most Linux systems, the correct toolchain gets installed when you install the `arm-none-eabi-gcc` (or `gcc-arm-none-eabi`) package.
On some Linux distributions, you will also have to explicitly install `libnewlib-arm-none-eabi`.

### Installing stlink
To flash binaries onto most development boards, **pqm4** is using [stlink](https://github.com/texane/stlink).
Depending on your operating system, stlink may be available in your package manager -- if not, please
refer to the stlink Github page for instructions on how to [compile it from source](https://github.com/texane/stlink/blob/master/doc/compiling.md)
(in that case, be careful to use libusb-1.0.0-dev, not libusb-0.1).

### Installing OpenOCD
For the `nucleo-l4r5zi` board [OpenOCD](http://openocd.org) (tested with version 0.12) is used for flashing binaries.
Depending on your operating system, OpenOCD may be available in your package manager -- if not, please
refer to the OpenOCD README for instructions on how to [compile it from source](http://openocd.org/doc-release/README).

### Python3
The benchmarking scripts require Python >= 3.10.

### Installing pyserial and tqdm
The host-side Python code requires the [pyserial](https://github.com/pyserial/pyserial) (>= 3.4) and [tqdm](https://github.com/tqdm/tqdm) (>= 4.36.0) modules.
They can be installed from PyPI by calling `pip3 install -r requirements.txt`.
If you do not have `pip3` installed yet, you can typically find it as `python3-pip` (Debian, Ubuntu) or `python-pip` (Arch) using your package manager.

### Installing QEMU >=5.2
The `mps2-an386` platform is simulated with the [QEMU](https://www.qemu.org/)
ARM system emulator. You'll need at least version 5.2.
On Apple silicon Macs, QEMU 5.2 does not run; use a recent version (e.g., from Homebrew).
If you don't target this platform, you can skip the installation.

### Submodules
The following submodules are obtained by `git clone --recurse-submodules`:

- `libopencm3`: commit `1f3abd4` of [libopencm3/libopencm3](https://github.com/libopencm3/libopencm3/tree/1f3abd43763fa39d23e737602b6d0011a45c70b2)
- `mupq`: commit `0a7c576` of [mupq/mupq](https://github.com/mupq/mupq/tree/0a7c576923c7d00de49e4ce25b446451dc4fad3f)

## Files in this archive

- `crypto_sign`: contains the implementations for ML-DSA-44, ML-DSA-65, and ML-DSA-87
  - `ml-dsa-44`
    - `m4f`: From pqm4; our baseline.
    - `m4f_4ins_ntt`: our implementation, derived from `m4f`.
      - `ntt.S`, `macros.i`, `ntt.h`: the new NTT, INTT, and `layer12_noreduce_ntt`.
      - `poly.h`, `poly.c`, `polyvec.h`, `polyvec.c`, `sign.c`: s1 (key generation) and c (signing and verification) use `layer12_noreduce_ntt`.
      - All other files are the same as in `m4f`.
  - `ml-dsa-65`, `ml-dsa-87`
    - `m4f`: From pqm4.
    - `m4f_4ins_ntt`: the same as `ml-dsa-44/m4f_4ins_ntt`, except `config.h` (the parameter set).
  - `f_speed.c`: From [UIC-ESLAS/Dilithium-Multi-Moduli](https://github.com/UIC-ESLAS/Dilithium-Multi-Moduli); Firmware used for benchmarking parts of the scheme, with the small-input NTT (`poly_layer12_noreduce_ntt`) added. Can be used by using `poly_benchmarks.py`.
  - `ntt_test.c`, `ntt_official.h`: firmware for testing the NTT, the INTT, and `layer12_noreduce_ntt` against the reference implementation.
- `common`: From pqm4; contains code that is shared between different schemes
- `mk`: From pqm4; only the make rules of the platforms `nucleo-l4r5zi` and `mps2-an386` are kept, `ntt-tests.mk` (the make rules of `f_speed` and `ntt_test`) is added, and `schemes.mk` is `mupq/mk/schemes.mk` without the KEM parts.
- `scripts`: scripts for the tests and for the benchmarks of Section 4 of the paper (see the next sections).
  - `bench.py`: copy of `benchmarks.py` of pqm4 that skips the `clean` implementation of PQClean.
  - `cycle_reduction.py`: cycle reduction of `m4f_4ins_ntt` against `m4f` (Table 4), from the results read by the `Converter` of pqm4.
  - `code_size.py`: code size of the transforms (Table 5) from the object file of `ntt.S`.
  - `run_qemu.py`, `run_hex.py`: run one firmware in QEMU or on the NUCLEO-L4R5ZI and print its output.
- `poly_benchmarks.py`: From [UIC-ESLAS/Dilithium-Multi-Moduli](https://github.com/UIC-ESLAS/Dilithium-Multi-Moduli); This script is used for building, flashing, and evaluating the outputs produced by `f_speed.c` (Table 3). The desired algorithms can be set in the code; the serial device and the number of iterations are given with `-u` and `-i`, as in the scripts of pqm4.
- `interface.py`: From pqm4; only the platforms `nucleo-l4r5zi` and `mps2-an386` (QEMU) are kept.
- `benchmarks.py`: From pqm4; This script is used for building, flashing, and evaluating the outputs produced by `speed.c` and `stack.c`.
- `convert_benchmarks.py`: From pqm4; converts the results in `benchmarks/` to a Markdown table (average, min, and max).
- `test.py`: From pqm4; This script is used for building, flashing, and evaluating the outputs produced by `test.c`.
- `testvectors.py`: From pqm4; This script is used for building, flashing, and evaluating the outputs produced by `testvectors.c`.
- `Makefile`: From pqm4; Makefile to build the code. The only changes are `include mk/ntt-tests.mk` and `include mk/schemes.mk` (instead of `mupq/mk/schemes.mk`).
- `mupq`: submodule from [mupq/mupq](https://github.com/mupq/mupq); the testing and benchmarking framework of pqm4.
  - `crypto_sign/speed.c`: Firmware for benchmarking the schemes' cycle counts. Can be used by using `benchmarks.py`.
  - `crypto_sign/stack.c`: Firmware for benchmarking the schemes' stack usage. Can be used by using `benchmarks.py`.
  - `crypto_sign/test.c`: Firmware for self-testing the schemes. Can be used by using `test.py`.
  - `crypto_sign/testvectors.c`: Firmware for computing testvectors. Can be used by using `testvectors.py`.
- `libopencm3`: submodule from [libopencm3/libopencm3](https://github.com/libopencm3/libopencm3); the firmware library for the ARM Cortex-M microcontrollers, used by pqm4.

## Testing

### 1. NTT, INTT, and small-input NTT

`ntt_test` compares the outputs of the NTT, the INTT, and the small-input NTT (`layer12_noreduce_ntt`) with the reference implementation (`ntt.c` of pq-crystals).

Using QEMU

```bash
make PLATFORM=mps2-an386 bin/ntt_test.bin
python3 scripts/run_qemu.py bin/ntt_test.bin
```

Using the NUCLEO-L4R5ZI (replace `/dev/tty.usbmodem*` with the serial device of your board)

```bash
make PLATFORM=nucleo-l4r5zi bin/ntt_test.hex
python3 scripts/run_hex.py /dev/tty.usbmodem* bin/ntt_test.hex
```

### 2. ML-DSA

Two tests of pqm4:
- `test`: Verifies key generation, signing, and verification work correctly.
- `testvectors`: Checks the outputs are identical to those of PQClean.

Using QEMU

```bash
python3 test.py -p mps2-an386 ml-dsa-44 ml-dsa-65 ml-dsa-87
```

```bash
python3 testvectors.py -p mps2-an386 ml-dsa-44 ml-dsa-65 ml-dsa-87
```

Using the NUCLEO-L4R5ZI (replace `/dev/tty.usbmodem*` with the serial device of your board)

```bash
python3 test.py -p nucleo-l4r5zi -u /dev/tty.usbmodem* ml-dsa-44 ml-dsa-65 ml-dsa-87
```

```bash
python3 testvectors.py -p nucleo-l4r5zi -u /dev/tty.usbmodem* ml-dsa-44 ml-dsa-65 ml-dsa-87
```

## Benchmarks

- Board: NUCLEO-L4R5ZI (STM32L4R5ZI). Following pqm4, the core is clocked at 20 MHz (`CLOCK_BENCHMARK`) to avoid flash wait states,
  and the cycles are counted with the SysTick timer (`hal_get_time` of pqm4).
- Compiler: arm-none-eabi-gcc 12.2.1 with the default flags of pqm4: `-O3 -g3 -mcpu=cortex-m4 -mthumb -mfloat-abi=hard -mfpu=fpv4-sp-d16`, `AIO=1`, without link-time optimization.

### 1. NTT, INTT, and small-input NTT
Cycle counts averaged over 1,000 executions (corresponding to Table 3 in the paper):

```bash
python3 poly_benchmarks.py -u /dev/tty.usbmodem* -i 1000
```

Running 1,000 executions takes a few minutes, and the results are appended to `poly_benchmarks.txt`. For a quick check, pass a smaller `-i` value; for example, `-i 10` finishes in a few seconds.

| | NTT | NTT (small input) | INTT |
|---|---:|---:|---:|
| pqm4 `m4f` | 8,380 | –\* | 8,759 |
| `m4f_4ins_ntt` | **7,482** | **7,098** | **8,188** |
| cycle reduction | 10.7% | 15.3% | 6.5% |

\* The cycle reduction of the small-input NTT is calculated against pqm4's general NTT.

\* The INTT cycle counts include the final scaling.

### 2. Key generation, signing, and verification
Cycle counts averaged over 10,000 executions with the hardware RNG (corresponding to Table 4 in the paper), measured with the speed benchmark of pqm4.

First, run the speed benchmark. Running 10,000 executions takes about 10 hours, and the results are written to `benchmarks/speed/`. For a quick check, pass a smaller `-i` value; for example, `-i 10` finishes in a few seconds. 
(`scripts/bench.py` is `benchmarks.py` of pqm4 without the `clean` implementation of PQClean.)

```bash
python3 scripts/bench.py -p nucleo-l4r5zi -u /dev/tty.usbmodem* -i 10000 --nostack --nohashing --nosize ml-dsa-44 ml-dsa-65 ml-dsa-87
```

Second, print the average, minimum, and maximum cycle counts with `convert_benchmarks.py` of pqm4. 
(It uses all results in `benchmarks/`, so remove the results of earlier runs first.)

```bash
python3 convert_benchmarks.py md
```

Third, print the cycle reduction of `m4f_4ins_ntt` against `m4f`:

```bash
python3 scripts/cycle_reduction.py
```

| | | KeyGen | Sign | Verify |
|---|---|---:|---:|---:|
| ML-DSA-44 | `m4f` | 1,425,979 | 3,828,579 | 1,420,142 |
| | `m4f_4ins_ntt` | **1,418,311** | **3,814,791** | **1,409,416** |
| | cycle reduction | 0.54% | 0.36% | 0.76% |
| ML-DSA-65 | `m4f` | 2,517,354 | 6,131,811 | 2,413,891 |
| | `m4f_4ins_ntt` | **2,507,524** | **6,080,477** | **2,399,349** |
| | cycle reduction | 0.39% | 0.84% | 0.60% |
| ML-DSA-87 | `m4f` | 4,275,253 | 8,059,398 | 4,192,668 |
| | `m4f_4ins_ntt` | **4,261,331** | **7,997,766** | **4,173,294** |
| | cycle reduction | 0.33% | 0.76% | 0.46% |

### 3. Code size
Code size in bytes (corresponding to Table 5 in the paper).

Baseline `m4f`:

```bash
make PLATFORM=nucleo-l4r5zi IMPLEMENTATION_PATH=crypto_sign/ml-dsa-44/m4f obj/crypto_sign/ml-dsa-44/m4f/ntt.S.o
python3 scripts/code_size.py obj/crypto_sign/ml-dsa-44/m4f/ntt.S.o
```

`m4f_4ins_ntt`:

```bash
make PLATFORM=nucleo-l4r5zi IMPLEMENTATION_PATH=crypto_sign/ml-dsa-44/m4f_4ins_ntt obj/crypto_sign/ml-dsa-44/m4f_4ins_ntt/ntt.S.o
python3 scripts/code_size.py obj/crypto_sign/ml-dsa-44/m4f_4ins_ntt/ntt.S.o
```

| | `m4f` | `m4f_4ins_ntt` |
|---|---:|---:|
| NTT code | 1,476 | 1,384 |
| NTT code (small input) | – | 120 |
| INTT code | 1,072 | 1,024 |
| NTT table | 1,020 | 1,024 |
| INTT table | 2,044 | 2,560 |
| Total (`.text` + `.rodata`) | **5,632** | **6,132** |

### 4. Stack usage
Stack usage in bytes, the maximum of 10 runs, measured with the stack benchmark of pqm4.

First, run the following command 10 times, and the results are written to `benchmarks/stack/`.

```bash
python3 benchmarks.py -p nucleo-l4r5zi -u /dev/tty.usbmodem* --nospeed --nohashing --nosize ml-dsa-44 ml-dsa-65 ml-dsa-87
```

Second, print the maximum stack usage with `convert_benchmarks.py` of pqm4.
(It uses all results in `benchmarks/`, so remove the results of earlier runs first.)

```bash
python3 convert_benchmarks.py md
```

| | | KeyGen | Sign | Verify |
|---|---|---:|---:|---:|
| ML-DSA-44 | `m4f` | 38,296 | 44,816 | 9,020 |
| | `m4f_4ins_ntt` | 38,296 | 44,816 | 9,020 |
| ML-DSA-65 | `m4f` | 60,824 | 68,872 | 9,996 |
| | `m4f_4ins_ntt` | 60,824 | 68,872 | 9,888 |
| ML-DSA-87 | `m4f` | 97,688 | 107,892 | 12,060 |
| | `m4f_4ins_ntt` | 97,688 | 107,892 | 12,060 |

## References

[AHKS22] Amin Abdulrahman, Vincent Hwang, Matthias J. Kannwischer, and Amber Sprenkels. Faster Kyber and Dilithium on the Cortex-M4. ACNS 2022, LNCS 13269, pages 853–871, 2022.  
[GKS21] Denisa O. C. Greconici, Matthias J. Kannwischer, and Amber Sprenkels. Compact Dilithium implementations on Cortex-M3 and Cortex-M4. IACR TCHES, 2021(1):1–24, 2021.  
[HAZ+24] Junhao Huang, Alexandre Adomnicai, Jipeng Zhang, Wangchen Dai, Yao Liu, Ray C. C. Cheung, Çetin Kaya Koç, and Donglong Chen. Revisiting Keccak and Dilithium implementations on ARMv7-M. IACR TCHES, 2024(2):1–24, 2024.  
[ZZS+25] Jieyu Zheng, Haoliang Zhu, Zhenyu Song, Zheng Wang, and Yunlei Zhao. Optimized vectorization implementation of CRYSTALS-Dilithium. IEEE TDSC, 22(5):5730–5743, 2025.

## License

The licenses of the original sources apply: see pqm4, mupq, the license information at the top of the files,
and the `LICENSE` file in the root (Apache License 2.0, from UIC-ESLAS/Dilithium-Multi-Moduli).
