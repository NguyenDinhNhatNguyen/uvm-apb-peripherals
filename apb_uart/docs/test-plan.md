# apb_uart test plan

Rule IDs refer to [spec.md](spec.md). Tests are in `tb/tst`, the steps are tasks of `ua_base_test`.

| ID | Rule | Check | Stimulus | Checker | Coverage | Priority | Status | Remark |
|---|---|---|---|---|---|---|---|---|
| U1 | R2 | Reset values | `uvm_reg_hw_reset_seq` (`ua_reg_test`) | register model, `ua_sb`, SVA `A_TX_RESET` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-17 |
| U2 | R3 | Register bits, upper bits 0, read-only bits | `uvm_reg_bit_bash_seq` on `CTRL`, `BAUD`, `IER`, all ones, writes to `STATUS` and `ISR[1:0]` | register model, `ua_sb` | `cx_reg_op` | P0 | Done | PASS in regression 2026-12-17 |
| U3 | R1 | `PSLVERR` on unmapped offsets only | read and write 0x18, 0x1C | `ua_sb` | `cp_slverr` | P0 | Done | PASS in regression 2026-12-17 |
| U4 | R4 | TX frame in all 24 formats | 4 bytes per format (00, FF, 2 random) at 8 clocks per bit (`ua_tx_test`) | passive UART monitor on `tx`, `ua_sb` | `uart_cov.cx_format` (tx agent) | P0 | Done | PASS in regression 2026-12-17 |
| U5 | R4 | Bit time | `BAUD` 4, 37, 300 | `ua_sb` | `cg_baud` | P0 | Done | PASS in regression 2026-12-17 |
| U6 | R5, R13 | `tx_en` gates the TX FIFO, a frame in progress ends | 3 bytes with `tx_en` 0, then 1, then a clear during a frame | `ua_sb`, `STATUS.tx_busy` | `cp_tx_busy` | P0 | Done | PASS in regression 2026-12-17 |
| U7 | R7, R10 | RX in all 24 formats | 3 frames per format (`ua_rx_test`) | `ua_sb` RX FIFO model | `uart_cov.cx_format` (rx agent) | P0 | Done | PASS in regression 2026-12-17 |
| U8 | R7 | Bit time and back-to-back frames | `BAUD` 4, 37, 300, no idle bit between frames | `ua_sb` | `cg_baud` | P0 | Done | PASS in regression 2026-12-17 |
| U9 | R10, R14 | RX FIFO full, read when empty, `rx_en` 0 | 8 frames, 9 reads, 1 frame with `rx_en` 0 | `ua_sb` | `cp_rx_full` | P0 | Done | PASS in regression 2026-12-17 |
| U10 | R8, R12 | Parity and frame error flags, `irq` | one frame with each error (`ua_err_test`) | `ua_sb`, `irq` checked at every `ISR` read | `cg_isr` | P0 | Done | PASS in regression 2026-12-17 |
| U11 | R11, R12 | Write 1 clears one bit only | clear `parity_err`, `frame_err` must stay | `ua_sb` | `cg_isr` | P0 | Done | PASS in regression 2026-12-17 |
| U12 | R9 | RX overrun | 9 frames, no read | `ua_sb` | `cp_ovr` | P0 | Done | PASS in regression 2026-12-17 |
| U13 | R6 | TX overflow | 9 writes with `tx_en` 0, then 8 frames out | `ua_sb` | `cp_tovf`, `cp_tx_full` | P0 | Done | PASS in regression 2026-12-17 |
| U14 | all | Random mix | random formats and `BAUD` 4 to 40, writes, frames with 10 percent errors, reads, `IER` and `ISR` writes (`ua_rand_test`) | `ua_sb` | all | P1 | Done | PASS in regression 2026-12-17 |
| U15 | R7 | Start-bit glitch shorter than half a bit | low pulses of 1 to 7 clocks at 16 clocks per bit, each before a frame (`ua_edge_test`) | `ua_sb` | none | P2 | Done | PASS in regression 2026-12-22. Mutant check: the start-bit check of the receiver removed is caught |
| U16 | R11 | Clear and new event in the same clock | `ISR` clear from 8 clocks before to 2 clocks after a parity and frame error, one clear in the clock of the error (`ua_edge_test`) | `ua_sb`, `irq` level after each clear | none | P2 | Done | PASS in regression 2026-12-22. Mutant check: clear wins over a new event is caught |
| U17 | R2 | Reset in the middle of a frame | reset at 5 points of a TX and an RX frame, bytes in both FIFOs, then reset values and normal frames (`ua_edge_test`) | `ua_sb` reset of its model, `reset()` of the register model, `STATUS` read | none | P2 | Done | PASS in regression 2026-12-22. Mutant checks: `tx_busy` and the FIFO write pointer without reset are caught |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/apb_uart_bug_parity.sv` | TX parity even and odd swapped | U4, U5 |
| `dut/bugs/apb_uart_bug_w1c.sv` | any `ISR` write clears every sticky bit | U11 |

Priority: P0 must, P1 should, P2 could.

Totals: 17 Done, 0 In progress, 0 Not started.
