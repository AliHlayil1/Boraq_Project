#!/usr/bin/env bash
# Analysis and database tests together, then every package's tests. Run from the repository root.
# Logs go to build/monorepo. More overlap than this ran the computer out of memory.
L="$PWD/build/monorepo"; mkdir -p "$L"; t0=$SECONDS; fail=0
(flutter analyze --no-pub > "$L/analyze.log" 2>&1; r=$?; echo "analyze exit=$r $(tail -n 1 "$L/analyze.log")"; exit $r) & a=$!
(cd supabase/tests && npm test > "$L/db.log" 2>&1; r=$?; echo "database exit=$r $(grep -E ' (pass|fail) ' "$L/db.log" | tr '\n' ' ')"; exit $r) & b=$!
wait $a || fail=1; wait $b || fail=1
pids=()
for d in apps/* packages/*; do
  [ -d "$d/test" ] || continue
  n=$(basename "$d"); j=2; [ "$n" = admin ] && j=6
  (cd "$d" && flutter test --no-pub -j $j > "$L/test_$n.log" 2>&1; r=$?; echo "test $n exit=$r $(tail -n 1 "$L/test_$n.log" | tail -c 60)"; exit $r) & pids+=($!)
  sleep 3 # two Flutter commands starting at the same moment fight over one file
done
for p in "${pids[@]}"; do wait "$p" || fail=1; done
echo "$((SECONDS-t0))s"; exit $fail
