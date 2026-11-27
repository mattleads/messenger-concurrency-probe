<?php

namespace App\Probe;

use Amp\Cancellation;
use Amp\Parallel\Worker\Task;
use Amp\Sync\Channel;

final class SleepTask implements Task
{
    public function __construct(private readonly int $seconds)
    {
    }

    public function run(Channel $channel, Cancellation $cancellation): mixed
    {
        $channel->send('started');
        sleep($this->seconds);

        return 'done';
    }
}
