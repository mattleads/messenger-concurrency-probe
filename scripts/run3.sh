#!/bin/bash
# Scenario 3: mixed load on a cold worker, pings every 5 s for 90 s; then the same load again on the same warm worker.
set -e
cd "$(dirname "$0")/.."
LABEL=$1
OUT=results/$LABEL.txt
LOAD="slow:60,slow:3,slow:3,slow:3,slow:3,slow:3,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast,fast"
rm -f var/data.db var/ping-waits.log
bin/console messenger:setup-transports -q
echo "load=$LOAD (26 msgs) + 18 pings per batch, concurrency=4, time-limit=215" > "$OUT"
START=$(python3 -c 'import time;print(time.time())')
( bin/console messenger:consume async --concurrency=4 --time-limit=215 -vv 2>&1 | while IFS= read -r line; do printf '%s %s\n' "$(python3 -c "import time;print(f'{time.time()-$START:7.3f}')")" "$line"; done | grep -E 'Received|handled successfully|Stopping|Worker stopped' > results/$LABEL.worker.log ) &
WPID=$!
sleep 0.5
bin/console app:dispatch "$LOAD"
for i in $(seq 1 18); do bin/console app:dispatch ping --batch=cold; sleep 5; done
# batch A is done after about 100 s; the worker is still running and warm
bin/console app:dispatch "$LOAD"
for i in $(seq 1 18); do bin/console app:dispatch ping --batch=warm; sleep 5; done
wait $WPID
echo "worker log: results/$LABEL.worker.log ($(wc -l < results/$LABEL.worker.log) lines)" >> "$OUT"
echo "ping waits (batch pid ms):" >> "$OUT"; cat var/ping-waits.log >> "$OUT"
python3 - "$OUT" <<'PY' >> "$OUT"
import sys,collections
d=collections.defaultdict(list)
for l in open(sys.argv[1]):
    p=l.split('\t')
    if len(p)==3 and p[0] in ('cold','warm'): d[p[0]].append(int(p[2]))
for k,v in d.items(): print(f"{k}: n={len(v)} avg={sum(v)/len(v):.0f}ms max={max(v)}ms min={min(v)}ms")
PY
cat "$OUT"
