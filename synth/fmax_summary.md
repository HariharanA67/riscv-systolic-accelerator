# Synthesis results (quoted from local logs)

The `.log` files in this folder are generated locally by the scripts in `synth/` and are gitignored. This file quotes the lines the README cites, so the numbers can be checked without the logs. Reproduce any line with the grep command shown.

Target: LFE5U-45F, CABGA381, 25 MHz target (nextpnr-ecp5).

## Wrapper `systolic_top` (`synth/pnr.log`)

Pre-route (after `SA placement`), line 95:
    Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 50.32 MHz (PASS at 25.00 MHz)

Post-route (after `Routing complete.`, line 147), line 502:
    Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 52.85 MHz (PASS at 25.00 MHz)

Utilisation, line 50:
    TRELLIS_FF: 1492/43848

Reproduce: `grep -n "Max frequency\|Routing complete\|TRELLIS_FF" synth/pnr.log`

## Full SoC `soc_fit` (`synth/pnr_soc.log`, `synth/synth_soc.log`)

**Not reproduced by `synth/run_soc.sh` (this session):** that script gave post-route 54.73 MHz and pre-route 51.32 MHz, in `build/soc/pnr.log` (lines 91 and 563). The 53.22 MHz figure below comes from the earlier flow that wrote `pnr_soc.log`, and that flow is not identified in the repo.

Pre-route (after `SA placement`), line 100:
    Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 53.98 MHz (PASS at 25.00 MHz)

Post-route (after `Routing complete.`, line 162), line 575:
    Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 53.22 MHz (PASS at 25.00 MHz)

Utilisation after place-and-route:
    line 53: TRELLIS_FF: 1868/43848
    line 54: TRELLIS_COMB: 4779/43848
    line 30: DP16KD: 2/108
    line 31: MULT18X18D: 16/72 (Device utilisation block, lines 27-52)

Yosys pre-pack, `synth/synth_soc.log` line 5095:
    3321 LUT4

Reproduce the re-run: `bash synth/run_soc.sh` and `grep -n "Max frequency" build/soc/pnr.log`.

Reproduce the quoted log: `grep -n "Max frequency\|Routing complete\|TRELLIS_FF\|TRELLIS_COMB\|MULT18X18D\|DP16KD" synth/pnr_soc.log` and `grep -n "LUT4" synth/synth_soc.log | tail -3`

## Earlier figure not reproduced

Commit `5c6af01` (2026-10-13) says "fit 49 MHz (nextpnr)". No line in the logs above, or elsewhere in `synth/*.log`, shows 49 MHz. The figures above replace it.
