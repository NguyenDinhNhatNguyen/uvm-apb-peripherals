#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=600]
#   BUG=1 ./run_questa.sh      dut/bugs/apb_uart_bug_parity.sv (TX parity even and odd swapped)
#   BUG=2 ./run_questa.sh      dut/bugs/apb_uart_bug_w1c.sv (any ISR write clears every sticky bit)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"; V="$R/vip"
TEST="${1:-ua_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/apb_uart.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/apb_uart_bug_parity.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/apb_uart_bug_w1c.sv"
v -sv "$R/dut/apb_uart_fifo.sv" "$DUT"
v -sv "$V/apb/apb_if.sv" "$V/uart/uart_if.sv" "$R/inf/ua_if.sv"
v -sv "+incdir+$V/apb" "$V/apb/apb_pkg.svh"
v -sv "+incdir+$V/uart" "$V/uart/uart_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/ua_cfg_pkg.svh"
v "+incdir+$T/reg" "$T/reg/ua_reg_pkg.svh"
v "+incdir+$T/chk" "$T/chk/ua_chk_pkg.svh"
v "+incdir+$T/cov" "$T/cov/ua_cov_pkg.svh"
v "+incdir+$T/env" "$T/env/ua_env_pkg.svh"
v "+incdir+$T/seq" "$T/seq/ua_seq_pkg.svh"
v "+incdir+$T/tst" "$T/tst/ua_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
DO="cov.do"; [ "${WAVE:-0}" = 1 ] && DO="wave.do"   # WAVE=1 logs all signals to vsim.wlf
rm -f top.ucdb
vsim -c -coverage -assertdebug -sv_seed "${SEED:-random}" vopt_top -do "assertion pass -log off -enable -r /*; do $DO" "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "CHECKPOINT\]|summary|TEST (PASSED|FAILED)|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
vcover report -assert -details top.ucdb 2>/dev/null | awk '/^\//{a=$1} /\([0-9]+\) +[0-9]+ +[0-9]+ *$/{n++; if ($NF==0) {m++; z=z" "a}} END{printf "assertions: %d, never passed: %d%s\n", n, m, (m ? " (" substr(z,2) ")" : "")}'
