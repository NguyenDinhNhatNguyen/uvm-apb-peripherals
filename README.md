# uvm-apb-peripherals

UVM testbenches for APB peripherals with configuration registers: GPIO, interrupt controller, PWM, timer, watchdog and UART.

Part of [UVM-IP-Verification](https://github.com/NguyenDinhNhatNguyen/UVM-IP-Verification), split by topic. Same testbench style, scripts and license as the rest of the set.

Author: Nguyen Dinh Nhat Nguyen

UVM testbenches for small open-source IP blocks. Every testbench checks data with a reference and an actual path, prints clear `STIMULUS`, `EXPECTED`, `ACTUAL`, `MATCHED` or `MISMATCHED` lines, and has a bug-injection run that proves the testbench can fail.

| IP | Description | Status |
|---|---|---|
| [apb_gpio](apb_gpio) | APB GPIO with interrupts, own RTL, register and pin reference model, synchronizer timing check, two bug-injection runs | Done |
| [apb_timer](apb_timer) | APB timer and PWM, own RTL, cycle accurate model and PWM width measurement, two bug-injection runs | Done |
| [watchdog](watchdog) | APB watchdog with a key, own RTL, cycle accurate model and expiry period measurement, two bug-injection runs | Done |
| [apb_intc](apb_intc) | APB interrupt controller (8 sources, level or edge, mask, clear, fixed priority), own RTL, register model, two bug-injection runs | Done |
| [apb_pwm](apb_pwm) | APB PWM controller (4 channels, shared period, duty and polarity, shadowed registers), own RTL, cycle accurate model, two bug-injection runs | Done |
| [apb_uart](apb_uart) | APB UART (8-deep FIFOs, 5 to 8 bits, parity, 1 or 2 stop bits, error flags, interrupt), own RTL, testbench built from the uvm-vip APB and UART agents with a uvm_reg model, two bug-injection runs | Done |

## Tools

Tested with Questa 10.2c (local, UVM 1.1d): all 6 IPs, `./run_all.sh` ALL OK on 2026-12-17 (7 normal runs PASS, 12 bug runs CAUGHT, table in [UVM-IP-Verification/results](https://github.com/NguyenDinhNhatNguyen/UVM-IP-Verification/tree/main/results)). Questa 2021.2 was used for UART and SPI only. Not tested with other simulators.

## Run

All IPs in one command (normal runs and bug-injection runs, prints a table):

```
./run_all.sh              # about 10 to 15 minutes with Questa
./run_all.sh apb_gpio  # only the IPs named
NSEED=5 ./run_all.sh      # 5 random seeds per normal test, seeds printed; a failing seed is rerun with WAVE=1 into logs/
```

Each IP has a script that needs no `make`:

```
cd <ip>/sim
./run_questa.sh <test_name>             # random seed
SEED=1 ./run_questa.sh <test_name>      # fixed seed
BUG=1 ./run_questa.sh <test_name>       # DUT with a deliberate bug, expects UVM_ERROR
WAVE=1 SEED=1 ./run_questa.sh <test_name>  # also logs all signals to vsim.wlf
```

The course-style `Makefile` is also kept: `source env.sh; cd sim; make compile_<ip>; make run test_name=<test_name>`.

Sample logs are in `<ip>/results/`. Each test prints `[CHECKPOINT] n. <step> ... PASS/FAIL` at the end of every phase, so a failing run shows in the log which phase went wrong.

## License

MIT for the testbench code and the RTL written for this repository, see [LICENSE](LICENSE). The third-party DUTs keep their own licenses, see [LICENSE-NOTES.md](LICENSE-NOTES.md).
