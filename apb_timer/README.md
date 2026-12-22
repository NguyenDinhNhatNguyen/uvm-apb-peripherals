# apb_timer: APB timer and PWM testbench

UVM testbench for a 16 bit down-counting timer with periodic or one-shot interrupt and a PWM generator, with an APB slave interface, written for this repository (`dut/apb_timer.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
tm_demo_seq -> tm_driver (reset, APB write / read, waits) -> apb_timer
tm_monitor samples every clock -> tm_sb (register, timer and PWM model, PWM width measurement, coverage)
tmr_if: SVA A_PREADY_ACCESS, A_SLVERR_UNMAPPED, A_NO_SLVERR_MAPPED, A_OUTPUTS_KNOWN
```
The scoreboard mirrors the specification one clock at a time and checks `irq`, `pwm_out`, `PREADY`, `PSLVERR` and every read. A second check measures the high time and the period of `pwm_out` on the pin and compares them with the `DUTY` and `PERIOD` registers. It skips a measurement when the configuration was changed during or just before the interval, because the pulse can be cut short then.

## Test

`tm_demo_test`: reset values, register read back, periodic timer with `COUNT` reads, `IRQ_EN`, write 0 and write 1 to `STATUS`, disable and enable, one-shot, a clear in the same clock as an expiry (8 offsets), seven PWM configurations, changes of `DUTY` and `PERIOD` while running, timer and PWM together, unmapped offsets, then random operations with small values. Plusarg `+NUM_RAND=<n>` sets the random operations (default 300).

## Run

```
cd sim
./run_questa.sh tm_demo_test
BUG=1 ./run_questa.sh tm_demo_test      # PWM high time one clock too long
BUG=2 ./run_questa.sh tm_demo_test      # STATUS cannot be cleared
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `tm_demo_test`, 15 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: reads 119, read matched 119, read mismatched 0, writes 207, expirations 87, clear vs expiry collisions 4, pwm measure ok 89, pwm measure bad 0, pin errors 0, cg access 100.0%, cg state 100.0%, cg duty 100.0%, cg expire 100.0% | `results/tm_demo_test.log` |
| `BUG=1`: `pwm_out` is high while the counter is below or equal to `DUTY` | bug caught: `UVM_ERROR` 91, pin errors 63, pwm measure bad 28 | `results/tm_demo_test_bug1.log` |
| `BUG=2`: `EXPIRED` cannot be cleared by software | bug caught: `UVM_ERROR` 211, read mismatched 6, pin errors 205 | `results/tm_demo_test_bug2.log` |

## Limits

`PERIOD` of 0 is not used, the spec does not define it. Assertion pass counts from the regression of 2026-12-22: 4 assertions, every one passed at least once.
