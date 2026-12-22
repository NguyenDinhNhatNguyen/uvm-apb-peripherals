# apb_pwm: APB PWM controller testbench

UVM testbench for a 4 channel PWM with an APB slave interface (control register with enable and polarity, a shared period, a duty per channel, shadowed registers that act at the start of the next PWM cycle, an error response for unmapped offsets), written for this repository (`dut/apb_pwm.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. The APB driver and monitor follow the ones of `apb_intc`.

## Architecture

```
pw_demo_seq -> pw_driver (APB write/read, wait) -> apb_pwm
pw_monitor samples every clock -> pw_sb (register, counter and active value model; pwm, PREADY, PSLVERR and reads compared at every clock; coverage)
pw_if: SVA A_PREADY_ACCESS, A_SLVERR_UNMAPPED, A_NO_SLVERR_MAPPED, A_PWM_KNOWN
```
The scoreboard advances the model one step per clock and compares the four `pwm` pins with it at every clock, so the period, the high time, the polarity, the enable and the shadowing are checked on the pins. A separate measurement of the period and the duty on the pins (as done for `clk_div`) was not built.

## Test

`pw_demo_test`: reset values, register access, period 7 with several duties, polarity, changes of period and duty in the middle of a cycle, disable and enable, periods of 1, 2 and 5 clocks, unmapped offsets, then random operations. Plusarg `+NUM_RAND=<n>` sets the random operations (default 400).

## Run

```
cd sim
./run_questa.sh pw_demo_test
BUG=1 ./run_questa.sh pw_demo_test      # the high time is one clock too long
BUG=2 ./run_questa.sh pw_demo_test      # a DUTY write acts at once, not at the next cycle
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `pw_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks 2326, reads 90 (all matched), pin errors 0, PWM cycles 572, writes in the middle of a cycle 91 | `results/pw_demo_test.log` |
| `BUG=1`: high time plus one clock | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 561 (pin errors on `pwm`) | `results/pw_demo_test_bug1.log` |
| `BUG=2`: `DUTY` acts at once | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 88 (pin errors on `pwm`) | `results/pw_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

The period and duty are tested with small values (up to about 20 clocks), the 16 bit range is not swept. There is no dead time and no phase shift between channels. Assertion pass counts from the regression of 2026-12-22: 4 assertions, every one passed at least once. Not run on the course server.
