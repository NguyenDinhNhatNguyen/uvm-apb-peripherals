#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=600]
#   BUG=1 ./run_questa.sh      dut/bugs/apb_pwm_bug_duty.sv (duty is one clock too long)
#   BUG=2 ./run_questa.sh      dut/bugs/apb_pwm_bug_shadow.sv (a DUTY write acts at once, not at the next cycle)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-pw_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/apb_pwm.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/apb_pwm_bug_duty.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/apb_pwm_bug_shadow.sv"
v -sv "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/pw_if.sv"
v "+incdir+$T/tlm" "$T/tlm/pw_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/pw_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/pw_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/pw_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/pw_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/pw_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/pw_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
DO="cov.do"; [ "${WAVE:-0}" = 1 ] && DO="wave.do"   # WAVE=1 logs all signals to vsim.wlf
rm -f top.ucdb
vsim -c -coverage -assertdebug -sv_seed "${SEED:-random}" vopt_top -do "assertion pass -log off -enable -r /*; do $DO" "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|cg_acc=|cg_cyc=|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
vcover report -assert -details top.ucdb 2>/dev/null | awk '/^\//{a=$1} /\([0-9]+\) +[0-9]+ +[0-9]+ *$/{n++; if ($NF==0) {m++; z=z" "a}} END{printf "assertions: %d, never passed: %d%s\n", n, m, (m ? " (" substr(z,2) ")" : "")}'
