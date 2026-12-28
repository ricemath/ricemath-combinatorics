<?php

declare(strict_types=1);

namespace RiceMath\Combinatorics;

/** The kind of an error. The values 1 to 5 are the status codes of the C library. */
enum ErrorKind: int
{
    case INVALID_INPUT = 1;
    case LENGTH = 2;
    case OVERFLOW = 3;
    case NULL_POINTER = 4;
    case INTERNAL = 5;
    /** The C library could not be loaded. */
    case LIBRARY = 100;
}
