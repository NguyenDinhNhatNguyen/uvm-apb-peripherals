# watchdog: APB watchdog testbench

UVM testbench for a watchdog timer with an APB slave interface (key 0xA5 to kick, expiry pulse on `wdt_reset`), written for this repository (`dut/apb_wdt.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
wd_demo_seq -> wd_driver (reset, APB write / read, waits) -> apb_wdt
wd_monitor samples every clock -> wd_sb (register and counter model, wdt_reset period measurement, coverage)
wdt_if: SVA A_PREADY_ACCESS, A_SLVERR_UNMAPPED, A_NO_SLVERR_MAPPED, A_OUTPUT_KNOWN, A_RESET_PULSE
```
The scoreboard mirrors the specification one clock at a time and checks `wdt_reset`, `PREADY`, `PSLVERR` and every read. A second check measures the time between two `wdt_reset` pulses on the pin and compares it with `TIMEOUT + 1`. It skips an interval when `CTRL` or `KICK` was written in it.

## Test

`wd_demo_test`: reset values, register read back, expiry without kicks, write 0 and write 1 to `STATUS`, kicks at intervals shorter than the timeout, a kick in the same clock as the expiry (10 offsets), wrong keys with the watchdog on and off, disabled watchdog, unmapped offsets, then random operations with small values. Plusarg `+NUM_RAND=<n>` sets the random operations (default 300).

## Run

```
cd sim
./run_questa.sh wd_demo_test
BUG=1 ./run_questa.sh wd_demo_test      # any key reloads the counter
BUG=2 ./run_questa.sh wd_demo_test      # timeout one clock too long
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `wd_demo_test`, 15 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: reads 129, read matched 129, read mismatched 0, writes 271, expirations 242, good kicks 76, bad kicks 41, kick vs expiry collisions 20, period measure ok 141, period measure bad 0, pin errors 0, cg access 100.0%, cg events 100.0%, cg kick 100.0% | `results/wd_demo_test.log` |
| `BUG=1`: any value written to `KICK` reloads the counter | bug caught: `UVM_ERROR` 128, read mismatched 7, pin errors 116, period measure bad 5 | `results/wd_demo_test_bug1.log` |
| `BUG=2`: the counter is loaded with `TIMEOUT + 1` | bug caught: `UVM_ERROR` 390, read mismatched 42, pin errors 280, period measure bad 68 | `results/wd_demo_test_bug2.log` |

## Limits

`TIMEOUT = 0` is not used, the spec does not define it. Assertion pass counts from the regression of 2026-12-22: 5 assertions, every one passed at least once.
