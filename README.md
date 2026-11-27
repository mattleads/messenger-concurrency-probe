# Messenger `--concurrency` probe measurements

The measurement app behind the article *Messenger --concurrency in Symfony 8.2: What the First Message of Every Class Costs You*. It is a Symfony 8.2 skeleton with three message classes, one Doctrine transport on SQLite and a few scripts that dispatch messages and record how long each one waited.

Related upstream work:

- symfony/symfony#68311 and PR #68313: the first message of every class paused the whole parallel worker on 8.2.0-BETA2. Fixed in 8.2.0-RC1.
- symfony/symfony PR #68459: the parent process stops fetching while a child is inside a long handler, because the idle loop keeps sending flushes into a socket buffer that child does not read. Open against 8.2.

## Requirements

- PHP 8.4
- `amphp/parallel` (installed by `composer install`; `--concurrency` needs it)
- `sqlite3` PHP extension

No ext-parallel, no Postgres, no Docker. Every worker child boots through `bin/console`.

```
composer install
```

## Messages and handlers

| Message | Handler | Purpose |
|---|---|---|
| `SlowMessage(seconds)` | `sleep($seconds)` | A long handler, the "first message" that probes an unknown key |
| `FastMessage` | `usleep(500 ms)` | Filler |
| `Ping(dispatchedAt, batch)` | appends `batch, pid, wait in ms` to `var/ping-waits.log` | Measures the latency a message sees from dispatch to handling |

`bin/console app:dispatch "slow:10,fast,fast,ping"` dispatches a spec in order. `--batch=<name>` tags the pings.

## Scenarios

All scripts start a fresh SQLite database and a fresh worker with `--concurrency=4`, and write to `results/<label>.txt`. Run them from the repository root.

| Script | What it measures |
|---|---|
| `scripts/run.sh <label> <spec> <time-limit>` | S1: `slow:10,slow:10,slow:10,slow:10` with time-limit 25. S2: `slow:10,fast,fast,fast,ping,ping,ping` with time-limit 15. Prints the worker timeline and the ping waits. |
| `scripts/run3.sh <label>` | S3: a mixed load (one 60 s message, five 3 s messages, twenty fast ones) with a ping every 5 s for 90 s on a cold worker, then the same load again on the same warm worker. About four minutes. |
| `scripts/run-minimal.sh <label>` | The stall of PR #68459 on its own: warm the keys, dispatch one 60 s message, ping every 5 s. Without the fix the pings wait up to about 45 s while three children are idle. |
| `php stall/stall-probe.php [seconds]` | No Messenger at all: how many 100-byte sends to an amphp child that is inside `sleep()` succeed before one blocks the parent. |

Use `--time-limit`, not `--limit`, to stop the worker in these runs: a worker that stops after `--limit` releases its held messages at once, which hides the cost being measured.

## Results

`results/` holds the runs quoted in the article, made on macOS with PHP 8.4 NTS and 16 CPUs. Numbers on another machine differ; the shapes should not.
