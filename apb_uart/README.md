# apb_uart: APB UART testbench

UVM testbench for a UART with an APB3 slave interface, written for this repository (`dut/apb_uart.sv`, `dut/apb_uart_fifo.sv`). It has 8-deep TX and RX FIFOs, 5 to 8 data bits, even or odd parity, 1 or 2 stop bits, a bit time in `PCLK` cycles, sticky error flags (write 1 to clear) and an interrupt. The specification is in [docs/spec.md](docs/spec.md), the test plan in [docs/test-plan.md](docs/test-plan.md).

This is the first IP of the set that uses the reusable agents of [uvm-vip](https://github.com/NguyenDinhNhatNguyen/uvm-vip) instead of its own agent (copies in `vip/`, see [vip/README.md](vip/README.md)).

## Architecture

```
ua_base_test steps -> ua_reg_block (uvm_reg) -> apb_reg_adapter -> APB agent (active) -> apb_uart
                   -> ua_frame_seq -> UART agent on rx (active) -> apb_uart rx
apb_uart tx -> UART agent on tx (passive)

APB monitor  -> uvm_reg_predictor (register model mirror)
             -> ua_sb (registers, RX FIFO model, sticky ISR bits, irq at each ISR read)
             -> ua_cov (register x operation, BAUD values, ISR causes, FIFO full)
tx monitor   -> ua_sb (every byte written to DATA must come out, in order, with no error)
rx driver    -> ua_sb (byte and errors sent, the DUT must store them)
ua_if: SVA A_NO_X (irq, tx), A_TX_RESET; apb_if: APB protocol SVA of the VIP
```

## Tests

| Test | Steps |
|---|---|
| `ua_reg_test` | reset values (`uvm_reg_hw_reset_seq`), bit bash of `CTRL`, `BAUD`, `IER`, read-only bits, `PSLVERR` on 0x18 and 0x1C |
| `ua_tx_test` | 24 frame formats, `BAUD` 4, 37 and 300, `tx_en` gating |
| `ua_rx_test` | 24 frame formats, `BAUD` 4, 37 and 300 with back-to-back frames, RX FIFO full, read when empty, `rx_en` 0 |
| `ua_err_test` | parity and frame errors, write 1 to clear one bit, RX overrun, TX overflow, `irq` with several `IER` values |
| `ua_edge_test` | start-bit glitches of 1 to 7 clocks, `ISR` clear in the clocks around a new error, reset during a TX and an RX frame |
| `ua_rand_test` | random format and `BAUD` (4 to 40) every 25 operations, random writes, frames (10 percent with errors), reads, `IER` and `ISR` writes. `+NUM_RAND=<n>` (default 200) |
| `ua_demo_test` | the steps of the first four tests in order, used by `run_all.sh` |

Every step prints a checkpoint line, for example:

```
[CHECKPOINT] 10. R8, R12: parity error and frame error set ISR, irq follows IER ... PASS
[CHECKPOINT] 11. R11: write 1 clears only that bit, frame_err stays and keeps irq high ... PASS
```

## Run

```
cd sim
./run_questa.sh ua_demo_test
SEED=1 ./run_questa.sh ua_rand_test +NUM_RAND=500
BUG=1 ./run_questa.sh ua_demo_test      # TX parity even and odd swapped
BUG=2 ./run_questa.sh ua_demo_test      # any ISR write clears every sticky bit
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0.

## Results (Questa 10.2c, UVM 1.1d)

| Run | Result |
|---|---|
| `ua_demo_test`, seed 1 | 13 checkpoints PASS, `UVM_ERROR` 0, no assertion failure |
| `ua_rand_test`, seeds 1 to 5 | all PASS, 965 to 2571 APB transfers, 44 to 59 tx frames and 40 to 55 rx frames per seed |
| `BUG=1` | caught, first FAIL checkpoint 4 (24 TX formats): the tx monitor reports `parity_err=1` on the first frame with parity |
| `BUG=2` | caught, first FAIL checkpoint 11 (write 1 to clear): `ISR sticky bits: EXPECTED 0x2 ACTUAL 0x0` |

Coverage, `ua_demo_test` seed 1 merged with `ua_rand_test` seed 4: `ua_cov` 100 percent (all 4 covergroups), `uart_cov` of the VIP 100 percent (format cross on tx and rx). `apb_cov` of the VIP is 69 percent: the wait-state bins and the PSTRB bins can never be hit, because the DUT has no wait state and is an APB3 slave. These bins are left in the report on purpose, they are not excluded.

Assertion pass counts from the regression of 2026-12-22: 10 assertions, 2 never passed in any run: `A_STABLE_WAIT`, `A_STRB_READ`. Both are VIP assertions on wait states and PSTRB, which this DUT does not have.

## Explain it

- Why the TX check works on bytes, not on time: the tx monitor reports one item per frame, the scoreboard pops the oldest byte written to `DATA` and compares it with the data bits of the frame format. Time does not matter, only order. The cost is that the model cannot know when the TX FIFO is full while it drains, so the tests write only when `STATUS.tx_full` is 0, and the overflow test clears `tx_en` first, where the level is exact.
- Why `irq` is checked at `ISR` reads only: `irq` is a function of `ISR` and `IER`. At an `ISR` read the scoreboard has the exact value of `ISR` from the bus and `IER` from its model, so the check needs no timing model of when each flag is set.
- Debug path for `BUG=1`: the first error is at TX frame 9, which is the first frame with parity (formats go none, then even). Frames 1 to 8 with no parity pass, so the data path and the bit time are right. The error says `parity_err=1` and the data is correct, so only the parity bit is wrong. With odd parity the frames also fail. The waveform of `tx` for frame 9 shows the parity bit inverted, which points to the parity line of the frame builder in the RTL.
