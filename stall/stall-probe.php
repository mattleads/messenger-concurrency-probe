<?php
// How many 100-byte channel sends to a child that is inside sleep() succeed before one blocks the parent?
require __DIR__.'/../vendor/autoload.php';

use Amp\Parallel\Worker\ContextWorkerFactory;
use App\Probe\SleepTask;

$seconds = (int) ($argv[1] ?? 20);
$worker = (new ContextWorkerFactory())->create();
$execution = $worker->submit(new SleepTask($seconds));
$channel = $execution->getChannel();
echo 'child: ', $channel->receive(), "\n";
$t0 = microtime(true);
$payload = str_repeat('x', 100);
for ($i = 1; $i <= 2000; ++$i) {
    $t = hrtime(true);
    $channel->send($payload);
    $took = (hrtime(true) - $t) / 1e9;
    if ($took > 0.5) {
        printf("send #%d blocked for %.1f s (%.1f s after start, %d bytes sent before it)\n", $i, $took, microtime(true) - $t0, ($i - 1) * 100);
        break;
    }
}
if ($i > 2000) {
    echo "2000 sends, none blocked\n";
}
echo 'result: ', $execution->await(), "\n";
