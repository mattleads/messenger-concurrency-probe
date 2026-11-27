#!/bin/bash
# usage: run.sh <label> <dispatch-spec> <limit> [concurrency]
set -e
cd "$(dirname "$0")/.."
LABEL=$1; SPEC=$2; LIMIT=$3; CONC=${4:-4}
OUT=results/$LABEL.txt
rm -f var/data.db var/ping-waits.log
bin/console messenger:setup-transports -q
bin/console app:dispatch "$SPEC"
echo "spec=$SPEC limit=$LIMIT concurrency=$CONC version=$(composer show symfony/messenger 2>/dev/null | grep -E '^versions' | awk '{print $3}')" > "$OUT"
START=$(python3 -c 'import time;print(time.time())')
bin/console messenger:consume async --concurrency=$CONC --time-limit=$LIMIT -vv 2>&1 | while IFS= read -r line; do printf '%s %s\n' "$(python3 -c "import time;print(f'{time.time()-$START:7.3f}')")" "$line"; done | grep -E 'Received|handled successfully|Stopping|Worker stopped|pause|probe' >> "$OUT"
END=$(python3 -c 'import time;print(time.time())')
echo "wall=$(python3 -c "print(f'{$END-$START:.2f}')")s" >> "$OUT"
echo "ping waits (batch pid ms):" >> "$OUT"; cat var/ping-waits.log >> "$OUT" 2>/dev/null || true
cat "$OUT"
