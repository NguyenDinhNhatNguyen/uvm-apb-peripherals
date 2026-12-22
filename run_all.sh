#!/usr/bin/env bash
# Regression of all IPs with Questa. For every IP it runs the normal test and the bug-injection runs and prints a table.
#   ./run_all.sh              all IPs
#   ./run_all.sh apb_gpio  only the IPs named
# A normal run must give UVM_ERROR 0 and no assertion failure. A bug run must be caught: UVM_ERROR above 0 or an assertion failure.
# Each run compiles with vlog / vopt and simulates with vsim, so Questa has to be on the PATH.
#   NSEED=5 ./run_all.sh      each normal test on 5 random seeds (default 1); the seed is printed
# A failing normal run is run again with the same seed and WAVE=1, its waveform is kept in logs/.
# At the end, failures are grouped by their first error message.
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"

# ip | tests (comma separated) | plusargs added to every run | bug runs
TABLE="
apb_gpio|gp_demo_test||1 2
apb_timer|tm_demo_test||1 2
watchdog|wd_demo_test||1 2
apb_intc|ir_demo_test||1 2
apb_pwm|pw_demo_test||1 2
apb_uart|ua_demo_test,ua_rand_test,ua_edge_test||1 2
"

WANT="$*"
fails=0
NSEED="${NSEED:-1}"
mkdir -p "$ROOT/logs"
: > "$ROOT/logs/failures.txt"
printf "%-12s %-16s %-12s %-11s %s\n" "IP" "test" "run" "seed" "result"
printf "%-12s %-16s %-12s %-11s %s\n" "------------" "----------------" "------------" "-----------" "------"

# one run: prints the result, sets RUN_OK to 1 when the run behaved as expected
run_one() {   # ip test plusargs bug(0|1|2) seed
  local ip="$1" test="$2" args="$3" bug="$4" seed="$5" out ue af cp
  out="$(cd "$ROOT/$ip/sim" && SEED="$seed" BUG="$bug" ./run_questa.sh "$test" $args 2>&1)"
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
  cp="$(echo "$out" | grep -m1 -E "\[CHECKPOINT\] .* FAIL" | sed -e 's/.*\[CHECKPOINT\] //' -e 's/ \.\.\. FAIL//' | cut -c1-60)"
  ap="$(echo "$out" | grep -m1 "^assertions:")"
  RUN_TEXT="UVM_ERROR=$ue assertion_failures=$af${ap:+, $ap}${cp:+, first FAIL checkpoint: $cp}"
  FIRST_ERR="$(echo "$out" | grep -m1 -E '^# (UVM_ERROR|UVM_FATAL) [^:]|^# \*\* Error' | sed -e 's/@ [0-9]*: [^ ]* //' -e 's/^# //' | cut -c1-110)"
}

while IFS='|' read -r ip tests args bugs; do
  [ -z "$ip" ] && continue
  if [ -n "$WANT" ] && ! echo " $WANT " | grep -q " $ip "; then continue; fi
  [ -d "$ROOT/$ip/sim" ] || { echo "$ip: folder not found"; fails=$((fails+1)); continue; }
  first_test="${tests%%,*}"
  for t in ${tests//,/ }; do
    for i in $(seq 1 "$NSEED"); do
      s=$((RANDOM * 32768 + RANDOM))
      run_one "$ip" "$t" "$args" 0 "$s"
      if [ "$RUN_OK" = 1 ]; then r="PASS"; else
        r="FAIL"; fails=$((fails+1)); echo "$FIRST_ERR|$ip $t seed $s" >> "$ROOT/logs/failures.txt"
        (cd "$ROOT/$ip/sim" && SEED="$s" WAVE=1 ./run_questa.sh "$t" $args > /dev/null 2>&1; mv -f vsim.wlf "$ROOT/logs/${ip}_${t}_${s}.wlf" 2>/dev/null)
      fi
      printf "%-12s %-16s %-12s %-11s %s  (%s)\n" "$ip" "$t" "${args:-normal}" "$s" "$r" "$RUN_TEXT"
    done
  done
  for b in $bugs; do
    run_one "$ip" "$first_test" "$args" "$b" 1
    if [ "$RUN_OK" = 1 ]; then r="CAUGHT"; else r="NOT CAUGHT"; fails=$((fails+1)); fi
    printf "%-12s %-16s %-12s %-11s %s  (%s)\n" "$ip" "$first_test" "BUG=$b" 1 "$r" "$RUN_TEXT"
  done
  (cd "$ROOT/$ip/sim" && rm -rf work *.ucdb transcript compile.log run.log design.bin vsim.wlf)
done <<< "$TABLE"

if [ -s "$ROOT/logs/failures.txt" ]; then
  echo; echo "failures grouped by first error:"
  cut -d'|' -f1 "$ROOT/logs/failures.txt" | sort | uniq -c
fi
echo
if [ "$fails" = 0 ]; then echo "ALL OK"; else echo "$fails run(s) did not behave as expected"; fi
exit $((fails > 0))
