<?php

declare(strict_types=1);

error_reporting(E_ALL);
set_error_handler(static function (int $level, string $message, string $file, int $line): bool {
    fwrite(STDERR, "PHP message ($level): $message in $file:$line\n");
    exit(1);
});
foreach (['ErrorKind', 'CombinatoricsException', 'U128', 'Library', 'Combinatorics'] as $name) {
    require_once dirname(__DIR__) . '/src/' . $name . '.php';
}

/** Stop with exit code 1 when the condition is false. */
function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL: $what\n");
        exit(1);
    }
}

/** Stop with exit code 1 when the two values differ. */
function same(mixed $got, mixed $want, string $what): void
{
    check($got === $want, $what . ': got ' . json_encode($got) . ', want ' . json_encode($want));
}
