# Licenses and sources

This repository holds UVM testbenches. Each IP folder has a `dut/` folder with the design under test (DUT) and a `tb/` folder with the testbench.

## Design under test

| IP | DUT source | License | Notes |
|---|---|---|---|
| `uart_rx` | `receiver.v` and `transmitter.v`, copyright 2023 Chandra prakash | MIT (`uart_rx/dut/LICENSE.txt`) | Used unchanged. `dut/bugs/receiver_bug.v` is a copy with one deliberate bug for bug-injection |
| `spi_master` | OpenCores SPI Master core by Simon Srot, APB interface added by Mark Peryer, spec rev 0.7 | LGPL v2.1 or later (text in the header of each RTL file) | Used unchanged. `dut/bugs/spi_shift_bug.v` is a copy with one deliberate bug |
| `uart_tx` | `transmitter.v`, copyright 2023 Chandra prakash | MIT (`uart_tx/dut/LICENSE.txt`) | Used unchanged. `dut/bugs/` holds two copies with one deliberate bug each |
| `sync_fifo` | `sync_fifo.sv` written for this repository | Same license as the testbench code (MIT, see the `LICENSE` file) | Specification in `sync_fifo/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `apb_gpio` | `apb_gpio.sv` written for this repository | Same license as the testbench code (MIT, see the `LICENSE` file) | Specification in `apb_gpio/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `mux` | `mux.sv` written for this repository from `mux/docs/spec.md` | Same license as the testbench code (MIT, see the `LICENSE` file) | Same module name and ports as the course mux. The course RTL is not copied into this repository. `dut/bugs/` holds two copies with one deliberate bug each |
| `arbiter` | `arbiter.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `arbiter/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `alu` | `alu.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `alu/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `sync_ram` | `sync_ram.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `sync_ram/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `crc8` | `crc8.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `crc8/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `apb_timer` | `apb_timer.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `apb_timer/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `watchdog` | `apb_wdt.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `watchdog/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `async_fifo` | `async_fifo.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `async_fifo/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `i2c_master` | OpenCores I2C master by Richard Herveille: `i2c_master_top.v`, `i2c_master_byte_ctrl.v`, `i2c_master_bit_ctrl.v`, `i2c_master_defines.v`, from `https://github.com/freecores/i2c` commit `7a1ae54a00bd63303086d9c7ff6fb4d26bf9f7f7` | Header of each file: "may be used and distributed without restriction provided that this copyright statement is not removed from the file and that any derivative work contains the original copyright notice and the associated disclaimer" | Used unchanged, headers kept. `dut/timescale.v` was written for this repository (one line). `dut/bugs/` holds two copies with one deliberate bug each, headers kept. Specification derived from the RTL in `i2c_master/docs/spec.md` |
| `barrel_shifter` | `barrel_shifter.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `barrel_shifter/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `lfsr` | `lfsr.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `lfsr/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `divider` | `divider.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `divider/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `multiplier` | `multiplier.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `multiplier/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `debouncer` | `debouncer.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `debouncer/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `clk_div` | `clk_div.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `clk_div/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `apb_intc` | `apb_intc.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `apb_intc/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `spi_slave` | `spi_slave.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `spi_slave/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `uart_fifo` | `uart_fifo.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `uart_fifo/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `axil_regfile` | `axil_regfile.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `axil_regfile/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `apb2wb` | `apb2wb.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `apb2wb/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `ecc_secded` | `ecc_secded.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `ecc_secded/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `apb_pwm` | `apb_pwm.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `apb_pwm/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `cdc_handshake` | `cdc_handshake.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `cdc_handshake/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |
| `ahb2apb` | `ahb2apb.sv` written for this repository | MIT, see the `LICENSE` file | Specification in `ahb2apb/docs/spec.md`. `dut/bugs/` holds two copies with one deliberate bug each |

Files written for this repository (RTL of the later IPs) are marked in their own README.

## Testbench

The testbench code was written by the repository owner, with the folder layout (`tlm`, `cfg`, `agt`, `chk`, `env`, `tst`), the `Makefile` and `env.sh` style taken from a university course skeleton (CE435). The contact details of the course instructor were removed from the headers.

The testbench code, the RTL written for this repository and the documentation are under the MIT license in the `LICENSE` file at the root. The MIT license of the root does not replace the licenses of the third-party DUTs above: `uart_rx/dut` and `uart_tx/dut` stay MIT (Chandra prakash), `spi_master/dut` stays LGPL v2.1 or later and `i2c_master/dut` keeps the OpenCores notice of Richard Herveille. The `Makefile`, `env.sh` and `*_pkg.svh` files follow a course skeleton, so the repository owner should confirm with the course that publishing them under MIT is allowed.

## Before publishing

- Check that the course allows publishing lab work.
- Keep the DUT license files and header notices.
