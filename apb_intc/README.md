# apb_intc: APB interrupt controller testbench

UVM testbench for an APB interrupt controller with 8 sources (level or edge sensitive per source), a mask register, a clear register and a fixed priority ID register, written for this repository (`dut/apb_intc.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. The APB driver and monitor follow the ones of `apb_timer`.

## Architecture

```
ir_demo_seq -> ir_driver (APB write/read, source change, wait) -> apb_intc
ir_monitor samples every clock -> ir_sb (register model, irq check, ID by a loop, coverage)
ir_if: SVA A_PREADY_ACCESS, A_SLVERR_UNMAPPED, A_NO_SLVERR_MAPPED, A_IRQ_KNOWN
```
The scoreboard keeps a model of `MASK`, `EDGE`, the event latches and the previous value of `src`. At every clock it checks `irq`, `PREADY` and `PSLVERR`, and every APB read against the model. An access can change `src` in the same clock, so a new edge and a clear of the same source can meet.

## Test

`ir_demo_test`: reset values, register access, level sources, edge sources with clear, priority for every source and every pair, mixed sources, then random operations. Plusarg `+NUM_RAND=<n>` sets the random operations (default 300).

## Run

```
cd sim
./run_questa.sh ir_demo_test
BUG=1 ./run_questa.sh ir_demo_test      # irq ignores the mask
BUG=2 ./run_questa.sh ir_demo_test      # priority reversed
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ir_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): reads 213, matched 213, pin errors 0, irq rises 24 | `results/ir_demo_test.log` |
| `BUG=1`: mask ignored | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 119 (pin errors on `irq`) | `results/ir_demo_test_bug1.log` |
| `BUG=2`: priority reversed | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 42 (`ID` read mismatches) | `results/ir_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

The priority is fixed, a configurable priority was not built. Only rising edges and active high levels exist. `src` changes only after a clock edge, so a change at the edge itself is not modelled. Assertion pass counts from the regression of 2026-12-22: 4 assertions, every one passed at least once. Not run on the course server.
