<?php

namespace App\MessageHandler;

use App\Message\Ping;
use Symfony\Component\DependencyInjection\Attribute\Autowire;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
final class PingHandler
{
    public function __construct(#[Autowire('%kernel.project_dir%/var/ping-waits.log')] private readonly string $logFile)
    {
    }

    public function __invoke(Ping $ping): void
    {
        $waitMs = (int) round((microtime(true) * 1_000_000 - $ping->dispatchedAtMicroseconds) / 1000);
        file_put_contents($this->logFile, \sprintf("%s\t%d\t%d\n", $ping->batch, getmypid(), $waitMs), \FILE_APPEND | \LOCK_EX);
    }
}
