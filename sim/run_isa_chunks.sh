#!/bin/bash
# Runs the 13 ISA chunks written by gen_isa_split.py through tb_isa_family.
# Fails on any wrong check, missing result, or a total that differs from the README.
cd "$(dirname "$0")" || exit 2
EXPECTED_CHUNKS=13
EXPECTED_CHECKS=1045
n=0; total=0; bad=0
for hex in prog_isa*.hex; do
  tag=${hex#prog_}; tag=${tag%.hex}
  n=$((n+1))
  line=$(vvp tb_isa_family +hex=$hex +exp=expect_$tag.txt +fin=final_addr_$tag.txt | grep -E "^FAMILY ")
  if [ -z "$line" ]; then
    echo "NO RESULT: $hex"; bad=$((bad+1)); continue
  fi
  checks=$(echo "$line" | sed -E 's/.*: ([0-9]+) checks.*/\1/')
  wrong=$(echo "$line"  | sed -E 's/.*, ([0-9]+) wrong.*/\1/')
  total=$((total+checks)); bad=$((bad+wrong))
  echo "$line"
done
echo "chunks=$n (expected $EXPECTED_CHUNKS) total_checks=$total (expected $EXPECTED_CHECKS) wrong=$bad"
if [ "$n" -eq "$EXPECTED_CHUNKS" ] && [ "$total" -eq "$EXPECTED_CHECKS" ] && [ "$bad" -eq 0 ]; then
  echo "RESULT: ALL ISA CHUNK CHECKS PASSED"
else
  echo "RESULT: ISA CHUNK CHECK FAILED"; exit 1
fi
