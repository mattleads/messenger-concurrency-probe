<?php

namespace App\Command;

use App\Message\FastMessage;
use App\Message\Ping;
use App\Message\SlowMessage;
use Symfony\Component\Console\Attribute\Argument;
use Symfony\Component\Console\Attribute\AsCommand;
use Symfony\Component\Console\Attribute\Option;
use Symfony\Component\Messenger\MessageBusInterface;

/**
 * Dispatches a spec like "slow:10,slow:10,fast,ping" in order.
 */
#[AsCommand('app:dispatch')]
final class DispatchCommand
{
    public function __construct(private readonly MessageBusInterface $bus)
    {
    }

    public function __invoke(#[Argument] string $spec, #[Option] string $batch = 'cold'): int
    {
        foreach (explode(',', $spec) as $item) {
            [$type, $arg] = array_pad(explode(':', $item, 2), 2, null);
            $this->bus->dispatch(match ($type) {
                'slow' => new SlowMessage((int) ($arg ?? 10)),
                'fast' => new FastMessage(),
                'ping' => new Ping((int) (microtime(true) * 1_000_000), $batch),
            });
        }

        return 0;
    }
}
