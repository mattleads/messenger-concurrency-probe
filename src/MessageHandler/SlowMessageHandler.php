<?php

namespace App\MessageHandler;

use App\Message\SlowMessage;
use Symfony\Component\Messenger\Attribute\AsMessageHandler;

#[AsMessageHandler]
final class SlowMessageHandler
{
    public function __invoke(SlowMessage $message): void
    {
        sleep($message->seconds);
    }
}
