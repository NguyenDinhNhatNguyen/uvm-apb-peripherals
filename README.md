# UVM-IP-Verification

Author: Nguyen Dinh Nhat Nguyen

UVM testbenches for small open-source IP blocks. Every testbench checks data with a reference and an actual path, prints clear `STIMULUS`, `EXPECTED`, `ACTUAL`, `MATCHED` or `MISMATCHED` lines, and has a bug-injection run that proves the testbench can fail.

| IP | Description | Status |
|---|---|---|
| [uart_rx](uart_rx) | UART receiver, 8N1, functional coverage, SVA, error injection | Done |
| [spi_master](spi_master) | OpenCores SPI master, APB side, outbound and inbound paths | Done |
| [uart_tx](uart_tx) | UART transmitter, SVA timing checks, busy-DV test, two bug-injection runs | Done |
| [sync_fifo](sync_fifo) | Synchronous FIFO, own RTL, spec and test plan first, queue reference model, SVA, coverage cross, two bug-injection runs | Done |
| [apb_gpio](apb_gpio) | APB GPIO with interrupts, own RTL, register and pin reference model, synchronizer timing check, two bug-injection runs | Done |
| [mux](mux) | Serializing mux, own RTL, queue reference model, also runs against the course mux, two bug-injection runs | Done |

## Tools

Tested with Questa 10.2c (local) and Questa 2021.2 (UART and SPI only, UVM 1.1d). Not tested with other simulators.

## Run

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
