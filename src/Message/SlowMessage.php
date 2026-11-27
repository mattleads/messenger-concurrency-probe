<?php

namespace App\Message;

final class SlowMessage
{
    public function __construct(public readonly int $seconds)
    {
    }
}
