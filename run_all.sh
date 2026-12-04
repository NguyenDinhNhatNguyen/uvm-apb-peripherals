#!/usr/bin/env bash
# Regression of all IPs with Questa. For every IP it runs the normal test and the bug-injection runs and prints a table.
#   ./run_all.sh              all IPs
#   ./run_all.sh arbiter alu  only the IPs named
# A normal run must give UVM_ERROR 0 and no assertion failure. A bug run must be caught: UVM_ERROR above 0 or an assertion failure.
# Each run compiles with vlog / vopt and simulates with vsim, so Questa has to be on the PATH.
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"

# ip | tests (comma separated) | plusargs added to every run | bug runs
TABLE="
uart_rx|uart_demo_test,uart_err_test||1
spi_master|spi_demo_test||1
uart_tx|utx_demo_test,utx_busy_test||1 2
sync_fifo|sf_demo_test||1 2
apb_gpio|gp_demo_test||1 2
mux|mx_demo_test||1 2
arbiter|ar_demo_test||1 2
alu|al_demo_test||1 2
sync_ram|rm_demo_test||1 2
crc8|cr_demo_test||1 2
apb_timer|tm_demo_test||1 2
watchdog|wd_demo_test||1 2
async_fifo|af_demo_test|+WR_PERIOD=10 +RD_PERIOD=25|1 2
i2c_master|ic_demo_test||1 2
barrel_shifter|bs_demo_test||1 2
lfsr|lf_demo_test||1 2
divider|dv_demo_test||1 2
multiplier|mu_demo_test||1 2
debouncer|db_demo_test||1 2
clk_div|cd_demo_test||1 2
apb_intc|ir_demo_test||1 2
spi_slave|ss_demo_test||1 2
uart_fifo|uf_demo_test||1 2
axil_regfile|ax_demo_test||1 2
apb2wb|br_demo_test||1 2
ecc_secded|ec_demo_test||1 2
apb_pwm|pw_demo_test||1 2
cdc_handshake|ch_demo_test||1 2
ahb2apb|ha_demo_test||1 2
"

WANT="$*"
fails=0
printf "%-12s %-16s %-12s %s\n" "IP" "test" "run" "result"
printf "%-12s %-16s %-12s %s\n" "------------" "----------------" "------------" "------"

# one run: prints the result, sets RUN_OK to 1 when the run behaved as expected
run_one() {   # ip test plusargs bug(0|1|2)
  local ip="$1" test="$2" args="$3" bug="$4" out ue af
  out="$(cd "$ROOT/$ip/sim" && BUG="$bug" ./run_questa.sh "$test" $args 2>&1)"
  ue="$(echo "$out" | grep -E "UVM_ERROR :" | tail -1 | sed 's/[^0-9]*//g')"
  af="$(echo "$out" | grep -E "assertion failures\)" | tail -1 | sed 's/.*: //')"
  [ -z "$ue" ] && ue=-1
  [ -z "$af" ] && af=-1
  RUN_OK=0
  if [ "$bug" = 0 ]; then
    [ "$ue" = 0 ] && [ "$af" = 0 ] && RUN_OK=1
  else
    { [ "$ue" -gt 0 ] || [ "$af" -gt 0 ]; } && RUN_OK=1
  fi
  RUN_TEXT="UVM_ERROR=$ue assertion_failures=$af"
}

while IFS='|' read -r ip tests args bugs; do
  [ -z "$ip" ] && continue
  if [ -n "$WANT" ] && ! echo " $WANT " | grep -q " $ip "; then continue; fi
  [ -d "$ROOT/$ip/sim" ] || { echo "$ip: folder not found"; fails=$((fails+1)); continue; }
  first_test="${tests%%,*}"
  for t in ${tests//,/ }; do
    run_one "$ip" "$t" "$args" 0
    if [ "$RUN_OK" = 1 ]; then r="PASS"; else r="FAIL"; fails=$((fails+1)); fi
    printf "%-12s %-16s %-12s %s  (%s)\n" "$ip" "$t" "normal" "$r" "$RUN_TEXT"
  done
  for b in $bugs; do
    run_one "$ip" "$first_test" "$args" "$b"
    if [ "$RUN_OK" = 1 ]; then r="CAUGHT"; else r="NOT CAUGHT"; fails=$((fails+1)); fi
    printf "%-12s %-16s %-12s %s  (%s)\n" "$ip" "$first_test" "BUG=$b" "$r" "$RUN_TEXT"
  done
  (cd "$ROOT/$ip/sim" && rm -rf work *.ucdb transcript compile.log run.log design.bin vsim.wlf)
done <<< "$TABLE"

echo
if [ "$fails" = 0 ]; then echo "ALL OK"; else echo "$fails run(s) did not behave as expected"; fi
exit $((fails > 0))
