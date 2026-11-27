<?php

namespace App\MessageHandler;

use App\Message\FastMessage;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
final class FastMessageHandler
{
    public function __invoke(FastMessage $message): void
    {
        usleep(500_000);
    }
}
