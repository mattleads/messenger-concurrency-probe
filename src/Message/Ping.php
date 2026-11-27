<?php

namespace App\Message;

final class Ping
{
    public function __construct(public readonly int $dispatchedAtMicroseconds, public readonly string $batch = 'cold')
    {
    }
}
