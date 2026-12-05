# INT8 Output-Stationary Systolic Matrix Multiplier (4x4) with PicoRV32

A Verilog design that multiplies two 4x4 signed INT8 matrices into 32-bit results.
A PicoRV32 RISC-V core drives the accelerator through memory-mapped registers.
A serial-I/O wrapper is also provided for a small FPGA pin count.

## Status (simulation only; no hardware run)

### Verified in simulation (Icarus Verilog)

#### Accelerator and wrapper
- `rtl/systolic_os_4x4.v` + `rtl/pe_os.v`: output-stationary 4x4 array. Verified with
  `sim/tb_systolic_os_flat.v` (PASSED) and `sim/tb_systolic_patterns.v` (patterns P1–P5, PASSED).
- `rtl/systolic_top.v`: serial-I/O wrapper.
  - `sim/tb_systolic_top.v`: 6 serial runs (random, extreme-value, identity), PASSED.
  - `sim/tb_systolic_sweep.v`: 1000 runs, 0 failed, PASSED.
  - `sim/tb_systolic_faults.v`: 3 fault cases, PASSED.
  - `sim/tb_systolic_misuse.v`: 5 host-misuse cases, PASSED.
  - `sim/tb_systolic_misuse2.v`: 2 cases (start during RUN and READ), PASSED.
  - `sim/tb_systolic_misuse3.v`: repeated-start and accumulate-cycle cases, PASSED.
  - `sim/tb_systolic_b2b.v`: 8 back-to-back runs with no reset between, PASSED.
  - `sim/tb_timing.v`: start-to-done is 11 cycles.

#### PicoRV32 core and SoC
- `rtl/soc_mini.v` + `rtl/accel_mmio.v`: PicoRV32 SoC with the accelerator at 0x8000_0000. `ENABLE_MUL` defaults to 1.
- Shift-and-add firmware (`tb_soc_sw`): seeds 1–100 × modes 0–3, 400 executions passed, all 16 outputs checked. Re-run 2026-11-29. Mode 0 cycle range 22,103–27,515 (seeds 1–100); mode 1 32,238; modes 2 and 3 27,950 and 29,038 (seed 1). Per-run results: `sim/build_sweep_sw/results.csv`, columns `seed,mode,status,done_cycle`.
- Firmware sweeps re-run 2026-11-29 (`sim/sweep_soc.sh`, seeds 1–100 × modes 0–3, 400 executions passed in each testbench, summary in `sim/build_sweep/summary.txt`): `tb_soc_c` fixed at 1,512 cycles; `tb_soc_opt` fixed at 1,327; `tb_soc_swmul` fixed at 5,382; `tb_soc_fit` fixed at 1,327. The full-SoC wrapper `tb_soc_fit_c` (1,512 cycles) was re-run for seed 7.
- Wait-state test (`sim/tb_wait_check.v`, stall wrapper in `sim/test_wrappers/`, not `rtl/`): 39 words checked against `expect_arith_add_0.txt`. Inputs come from `python3 sim/gen_families.py`. Single runs: `vvp tb_wait_check +stall=0` (seed 42) gave 1,089 cycles, 0 errors; `vvp tb_wait_check +stall=1 +seed=1344985883` gave 1,219 cycles, 377 stall cycles, 0 errors. Both pass. These two runs used a different wrapper, `test_wrappers/soc_mini_stall_variant.v`, so they are not rows of the sweep below.
- Wait-state sweep re-run 2026-11-29 (`sim/sweep_wait.sh`, wrapper `test_wrappers/soc_stall.v`): seeds 1–100 with stalls, 100/100 PASS, stall cycles 319–422 per run. Summary: `sim/wait_sweep_summary.log`; per-run results: `sim/build_wait/results.csv`. The script also records one no-stall check (`+stall=0 +seed=1`) as `0,0,PASS,0` in the CSV; it only confirms that the testbench printed PASSED and does not record a cycle count. The stall wrapper is a test-only copy of `soc_mini` and is not part of the RTL.

- ISA: (1) 30 family programs via `bash sim/run_families.sh` (871 checks, 0 wrong; saved output in `sim/isa_families_run.log`); (2) 13 ISA chunks from `sim/gen_isa_split.py`, run by `sim/run_isa_chunks.sh` (1,045 checks, 0 wrong; saved output in `sim/isa_chunks_run.log`). The two sets are not summed.

- Full SoC (`rtl/soc_fit.v`, the synthesis top): `sim/tb_soc_fit.v` (optimized firmware, 1,327 cycles), `sim/tb_soc_fit_c.v` (compiled-C firmware, 1,512 cycles), and `sim/tb_soc_fit_sw.v` (shift-and-add firmware, 22,103–27,515 cycles over seeds 1–100 in mode 0; 32,238, 27,950, and 29,038 in extreme modes 1–3). Each runs 100 seeds (mode 0) and the 3 extreme-value modes, checks all 16 C values, and PASSED.

### Performance (simulation only, whole-program cycles, PicoRV32)
Each row is one testbench's `done_cycle`: the cycle the program first reaches its return point (`0x8`).

| Path | Testbench | Cycles (seed 7, mode 0) | Sweep range (400 executions) |
|---|---|---|---|
| Accelerator, compiled C | `tb_soc_c` | 1,512 | 1,512 (fixed) |
| Accelerator, optimized C | `tb_soc_opt` (also `tb_soc_fit`) | 1,327 | 1,327 (fixed) |
| Hardware-MUL software | `tb_soc_swmul` | 5,382 | 5,382 (fixed) |
| Shift-and-add software | `tb_soc_sw` | 25,838 | 22,103–32,238 (data-dependent) |

Each testbench ran 400 times: seeds 1–100 in mode 0 (random inputs), plus modes 1–3 (fixed patterns) repeated 100 times each. Only `tb_soc_sw` showed cycle-count variation, which comes from data-dependent shift-and-add loops in `matmul_sw.c`. The other benches reported a single cycle count across all executions. Every execution compared all 16 C words to a software reference. Thus, 400 executions passed in each of the five testbenches (2,000 executions total), not 400 independent testbenches or test cases.

Cycle ratios from these measurements (whole-program, includes CPU copying A, B, and C; the rows are different programs, so these are not controlled speedup comparisons): optimized accelerator vs. shift-and-add software 16.7x–24.3x; optimized accelerator vs. hardware-MUL software 4.1x; compiled-C accelerator vs. hardware-MUL software 3.6x. Simulation only.

### Synthesis and place-and-route (Yosys + nextpnr-ecp5, LFE5U-45F, 25 MHz target)
- The `.log` files are generated locally by `synth/` scripts and are gitignored, so they are not in the repo. The lines these numbers come from are quoted in `synth/fmax_summary.md`. Those line numbers can only be checked on the machine that generated the logs.
- The 49 MHz figure in commit `5c6af01` is not supported by any log in the repo and is not used.
- `systolic_top` (LFE5U-45F, CABGA381): post-route fmax 52.85 MHz at 25 MHz target (`synth/pnr.log`; pre-route estimate 50.32 MHz). Place-and-route estimate only, not measured on hardware. Wrapper only, not the full SoC.
- `soc_fit` (full SoC: PicoRV32 + 4 KB RAM + accelerator, LFE5U-45F, CABGA381): post-route fmax **54.73 MHz** at 25 MHz target, reproduced by `synth/run_soc.sh` (`build/soc/pnr.log`, line 563; pre-route 51.32 MHz, line 91). An earlier flow reported 53.22 MHz (`synth/pnr_soc.log`); that flow is not identified and the figure is not reproduced. Yosys pre-pack: 3321 LUT4 (`synth/synth_soc.log`). Cell counts below are from the earlier flow (`synth/pnr_soc.log`): 4779 TRELLIS_COMB, 1868 TRELLIS_FF, 16 of 72 MULT18X18D, 2 of 108 DP16KD. Place-and-route estimate only, not measured on hardware.

## Not done
- No hardware run. `constraints/ulx3s_systolic.lpf`, `constraints/pin_map.csv`, and `constraints/soc_fit.lpf` are reference material; pin mapping is not verified against a board.
- Wait-state single runs cover seeds 42 and 7 only; the 100-seed stall sweep is separate (see above).
- The array is 4x4 only; it is not parameterized.
- The wrapper does not detect host data errors or short/long reads (by design; see spec).

## How to regenerate generated files
These files are gitignored and rebuilt from source:

- ISA chunks (13 programs with expected values and final addresses):
  `cd sim && python3 gen_isa_split.py`
- Firmware hex (from the linked ELF):
  `riscv32-unknown-elf-objcopy -O binary firmware/matmul_opt.elf /tmp/opt.bin && python3 gen_opt_hex.py`
  (same pattern for `matmul_sw_mul.elf` with `gen_swmul_hex.py`)
- Testbench binaries: `iverilog -g2009 -o <name> ...` (see "Run the simulations")

- Firmware ELFs are optional to rebuild; the committed `sim/prog_*.hex` files are the reference inputs. See `firmware/README.md`.

## Layout
- `rtl/` RTL modules
- `sim/` testbenches, program and hex generators
- `firmware/` C firmware, startup code, linker script
- `docs/` host protocol spec and architecture diagram
- `constraints/` ULX3S pin constraints and pin map (reference)
- `synth/` synthesis script and build outputs

## Run the simulations
- `bash sim/run_families.sh`: runs the 30 `gen_families.py` programs (871 checks) with their matching inputs; prints `RESULT: ALL FAMILY CHECKS PASSED`.
- ISA chunks: `cd sim && python3 gen_isa_split.py`, then run each `prog_isa<k>.hex` with its matching `expect_isa<k>.txt` and `final_addr_isa<k>.txt` via `+hex= +exp= +fin=`.