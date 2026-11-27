#!/bin/bash
# Minimal stall reproduction: warm keys, then one SlowMessage(60) alone, pings every 5 s. No burst.
# The flush-send statistics at the end need an instrumented ParallelExecutionStrategy that writes var/flush.log; they are skipped otherwise.
set -e
cd "$(dirname "$0")/.."
LABEL=$1; OUT=results/$LABEL.txt
rm -f var/data.db var/ping-waits.log var/flush.log
bin/console messenger:setup-transports -q
START=$(python3 -c 'import time;print(time.time())')
echo "minimal: warm-up slow:1,ping; +5s slow:60; ping every 5 s x14; concurrency=4 time-limit=80; start=$START" > "$OUT"
( bin/console messenger:consume async --concurrency=4 --time-limit=80 -vv 2>&1 | while IFS= read -r line; do printf '%s %s\n' "$(python3 -c "import time;print(f'{time.time()-$START:7.3f}')")" "$line"; done | grep -E 'Received|handled successfully|Stopping|Worker stopped' > results/$LABEL.worker.log ) &
WPID=$!
sleep 0.5
bin/console app:dispatch slow:1,ping --batch=warmup
sleep 5
bin/console app:dispatch slow:60
for i in $(seq 1 14); do bin/console app:dispatch ping --batch=warm; sleep 5; done
wait $WPID
echo "ping waits (batch pid ms):" >> "$OUT"; cat var/ping-waits.log >> "$OUT"
[ -f var/flush.log ] && python3 - "$START" var/flush.log >> "$OUT" <<'PY'
import sys
start=float(sys.argv[1]); n=0; slow=[]; bybusy={0:0,1:0}; bytes_=set()
for l in open(sys.argv[2]):
    t,rest=l.split(' ',1); t=float(t)-start; n+=1
    busy=int(rest.split('busy=')[1][0]); bybusy[busy]+=1
    took=float(rest.split('took=')[1].rstrip('s\n')); bytes_.add(int(rest.split('bytes=')[1].split()[0]))
    if took>0.5: slow.append(f"{t:8.3f} {rest.strip()}")
print(f"flush sends: {n} (to busy channels: {bybusy[1]}, to idle: {bybusy[0]}), serialized bytes per message: {sorted(bytes_)}")
print("sends slower than 0.5 s:"); print("\n".join(slow) or "none")
PY
cat "$OUT"; echo "--- worker log"; cat results/$LABEL.worker.log
