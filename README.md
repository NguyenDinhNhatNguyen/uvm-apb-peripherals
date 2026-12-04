# UVM-IP-Verification

Author: Nguyen Dinh Nhat Nguyen

The UART and SPI testbenches started as assignments for Special Topics in IC System Design 1 (CE434, Chuyên đề thiết kế hệ vi mạch 1), University of Information Technology (UIT), VNU-HCM. The mux RTL here is my own, written with the same ports as the sample mux from that course. The course RTL is not included.

UVM testbenches for small open-source IP blocks. Every testbench checks data with a reference and an actual path, prints clear `STIMULUS`, `EXPECTED`, `ACTUAL`, `MATCHED` or `MISMATCHED` lines, and has a bug-injection run that proves the testbench can fail.

| IP | Description | Status |
|---|---|---|
| [uart_rx](uart_rx) | UART receiver, 8N1, functional coverage, SVA, error injection | Done |
| [spi_master](spi_master) | OpenCores SPI master, APB side, outbound and inbound paths | Done |
| [uart_tx](uart_tx) | UART transmitter, SVA timing checks, busy-DV test, two bug-injection runs | Done |
| [sync_fifo](sync_fifo) | Synchronous FIFO, own RTL, spec and test plan first, queue reference model, SVA, coverage cross, two bug-injection runs | Done |
| [apb_gpio](apb_gpio) | APB GPIO with interrupts, own RTL, register and pin reference model, synchronizer timing check, two bug-injection runs | Done |
| [mux](mux) | Serializing mux, own RTL, queue reference model, also runs against the course mux, two bug-injection runs | Done |
| [arbiter](arbiter) | Round-robin arbiter, own RTL, expected-grant model, starvation check, two bug-injection runs | Done |
| [alu](alu) | 8 bit ALU with a 2 stage pipeline, own RTL, reference function, flag coverage, two bug-injection runs | Done |
| [sync_ram](sync_ram) | Simple dual-port RAM, own RTL, read-first memory model, two bug-injection runs | Done |
| [crc8](crc8) | CRC-8 generator, own RTL, model by polynomial division and the catalogue check value 0xF4, two bug-injection runs | Done |
| [apb_timer](apb_timer) | APB timer and PWM, own RTL, cycle accurate model and PWM width measurement, two bug-injection runs | Done |
| [watchdog](watchdog) | APB watchdog with a key, own RTL, cycle accurate model and expiry period measurement, two bug-injection runs | Done |
| [async_fifo](async_fifo) | Asynchronous FIFO with two independent clocks, own RTL, four clock configurations, two bug-injection runs | Done |
| [i2c_master](i2c_master) | OpenCores I2C master, Wishbone side, open-drain bus with a slave model (NACK, repeated START, clock stretching), bus decoder, SVA, two bug-injection runs | Done |
| [barrel_shifter](barrel_shifter) | 32 bit barrel shifter (shift, arithmetic shift, rotate), own RTL, reference function, two bug-injection runs | Done |
| [lfsr](lfsr) | 16 bit LFSR with tap mask and seed load, own RTL, reference model, period check, two bug-injection runs | Done |
| [divider](divider) | 16 bit unsigned divider (16 clocks, divide by zero flag), own RTL, reference by / and %, two bug-injection runs | Done |
| [multiplier](multiplier) | 16 x 16 signed multiplier (3 pipeline stages), own RTL, reference product, two bug-injection runs | Done |
| [debouncer](debouncer) | Input debouncer (8 clocks, 2 flop sync, edge pulses), own RTL, one clock reference model, two bug-injection runs | Done |
| [clk_div](clk_div) | Clock divider (ratio 2 to 255, 50 percent duty for odd ratios), own RTL, model and period measurement, two bug-injection runs | Done |
| [apb_intc](apb_intc) | APB interrupt controller (8 sources, level or edge, mask, clear, fixed priority), own RTL, register model, two bug-injection runs | Done |
| [spi_slave](spi_slave) | SPI slave (modes 0 to 3, multi byte frames, tri-state miso), own RTL, SPI master model with independent bus decoder, two bug-injection runs | Done |
| [uart_fifo](uart_fifo) | UART 8N1 with 16 byte transmit and receive FIFOs and sticky overflow and framing flags, own RTL, cycle accurate model, two bug-injection runs | Done |
| [axil_regfile](axil_regfile) | AXI4-Lite slave register file (3 RW registers, read-only ID, byte strobes, SLVERR), own RTL, five-channel master model, two bug-injection runs | Done |
| [apb2wb](apb2wb) | APB to Wishbone classic bridge (wait states, 16 clock timeout, PSLVERR), own RTL, Wishbone slave model with planned delays, two bug-injection runs | Done |
| [ecc_secded](ecc_secded) | SECDED extended Hamming encoder and decoder (32 data bits, 39 bit codeword), own RTL, reference model, every single and double bit error, two bug-injection runs | Done |
| [apb_pwm](apb_pwm) | APB PWM controller (4 channels, shared period, duty and polarity, shadowed registers), own RTL, cycle accurate model, two bug-injection runs | Done |
| [cdc_handshake](cdc_handshake) | Clock domain crossing handshake (toggle req/ack, two flop synchronizers, 32 bit word), own RTL, two clocks with changing ratios, event scoreboard, two bug-injection runs | Done |
| [ahb2apb](ahb2apb) | AHB-Lite to APB bridge (single 32 bit transfers, APB wait states, two cycle ERROR response), own RTL, AHB master and APB slave models, cycle accurate model, two bug-injection runs | Done |

## Tools

Tested with Questa 10.2c (local, UVM 1.1d): all IPs, with `./run_all.sh` giving 87 of 87 lines OK. Questa 2021.2 was used for UART and SPI only. Not tested with other simulators.

## Run

All IPs in one command (normal runs and bug-injection runs, prints a table):

```
./run_all.sh              # about 10 to 15 minutes with Questa
./run_all.sh arbiter alu  # only the IPs named
```

Each IP has a script that needs no `make`:

```
cd <ip>/sim
./run_questa.sh <test_name>             # random seed
SEED=1 ./run_questa.sh <test_name>      # fixed seed
BUG=1 ./run_questa.sh <test_name>       # DUT with a deliberate bug, expects UVM_ERROR
```

The course-style `Makefile` is also kept: `source env.sh; cd sim; make compile_<ip>; make run test_name=<test_name>`.

Sample logs are in `<ip>/results/`.

## License

MIT for the testbench code and the RTL written for this repository, see [LICENSE](LICENSE). The third-party DUTs keep their own licenses, see [LICENSE-NOTES.md](LICENSE-NOTES.md).
