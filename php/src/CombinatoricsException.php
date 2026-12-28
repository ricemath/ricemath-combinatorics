<?php

declare(strict_types=1);

namespace RiceMath\Combinatorics;

/** The one exception of the package. It has the fields of the C error detail. */
final class CombinatoricsException extends \RuntimeException
{
    public function __construct(
        public readonly ErrorKind $kind,
        public readonly string $argument,
        public readonly string $reason,
    ) {
        parent::__construct($kind->name . ': ' . $argument . ': ' . $reason);
    }
}
