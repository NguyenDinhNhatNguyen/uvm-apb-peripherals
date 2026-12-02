# apb_gpio: APB GPIO testbench

UVM testbench for an 8 bit GPIO with an APB slave interface, written for this repository (`dut/apb_gpio.sv`). It has registers for output data, direction, input data, interrupt enable and interrupt status (write 1 to clear), a 2 flip-flop input synchronizer and a rising edge interrupt. The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
gp_demo_seq -> gp_driver (reset, APB write / read, pin changes, waits) -> apb_gpio
gp_monitor samples every clock -> gp_sb (register and pin model, 2 flip-flop synchronizer, edge detect, W1C)
                               -> gp_cov (register x operation cross, pin and interrupt state)
gpio_if: SVA A_PREADY_ACCESS, A_SLVERR_UNMAPPED, A_NO_SLVERR_MAPPED, A_IRQ_KNOWN
```

The scoreboard mirrors the specification one clock at a time. At every clock it checks `gpio_out`, `gpio_oe`, `irq`, `PREADY` and `PSLVERR`, and on a read it compares `PRDATA`. Then it applies the write of that clock, the interrupt set and clear, and shifts the synchronizer.

The driver has an `OP_PINRD` operation: it changes the pins in the same clock as the setup phase of a read. The access is then sampled 2 clocks later, inside the window where the 2 flip-flop synchronizer still shows the old value. Without this operation a read of `DATA_IN` can never tell a 1 flip-flop synchronizer from a 2 flip-flop one (see the results).

## Test

`gp_demo_test`: reset values, walking 1 and corner values on every register, `DATA_OUT` and `DIR` against the pins, `DATA_IN` timing, interrupts with `INT_EN` on and off, write 1 and write 0 on `INT_STATUS`, a clear close to a new edge (gaps 0 to 5 clocks), unmapped offsets, then random operations. Plusarg `+NUM_RAND=<n>` sets the random operations (default 300).

## Run

```
cd sim
./run_questa.sh gp_demo_test
BUG=1 ./run_questa.sh gp_demo_test      # write 0 clears INT_STATUS
BUG=2 ./run_questa.sh gp_demo_test      # one synchronizer flip-flop on the DATA_IN path
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `gp_demo_test`, 15 random seeds | all passed: no read mismatch, no check error, no assertion failure, `cg_access` and `cg_state` 100%, at least one clear-versus-edge collision | `results/gp_demo_test.log` (one seed) |
| `BUG=1` | read mismatches and check errors (`INT_STATUS`, `irq`) | `results/gp_demo_test_bug1.log` |
| `BUG=2` | read mismatches on `DATA_IN` only | `results/gp_demo_test_bug2.log` |

The first version of the stimulus did not catch `BUG=2`: an APB read needs 2 clocks from setup to access, so every `DATA_IN` read after a pin change already saw the settled value. The `OP_PINRD` operation was added after this finding.

## Limits

No reset in the middle of traffic, no back-to-back APB transfers without an idle clock, no wait states (the DUT has none). The assertion pass counts were not collected.
