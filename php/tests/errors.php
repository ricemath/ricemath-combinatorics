<?php

declare(strict_types=1);

require __DIR__ . '/bootstrap.php';

use RiceMath\Combinatorics\Combinatorics as C;
use RiceMath\Combinatorics\CombinatoricsException;
use RiceMath\Combinatorics\ErrorKind;
use RiceMath\Combinatorics\U128;

function reject(callable $action, ErrorKind $kind, string $name): void
{
    try {
        $action();
    } catch (CombinatoricsException $error) {
        same($error->kind, $kind, "kind for $name");
        same($error->argument, $name, "name for $name");
        check($error->reason !== '' && str_contains($error->getMessage(), $error->reason), "reason for $name");
        return;
    }
    check(false, "expected an error for $name");
}

reject(fn () => C::permutationRank([0, 0]), ErrorKind::INVALID_INPUT, 'permutation');
reject(fn () => C::compose([0, 1], [0]), ErrorKind::LENGTH, 'q');
reject(fn () => C::permutationUnrank(U128::from(1), 0), ErrorKind::INVALID_INPUT, 'rank');
reject(fn () => C::necklaceCount(100, 100), ErrorKind::OVERFLOW, 'necklace_count');
reject(fn () => C::nextCombination(-1, []), ErrorKind::INVALID_INPUT, 'size');
reject(fn () => C::nextNecklace(-1, []), ErrorKind::INVALID_INPUT, 'size');
reject(fn () => C::permutationUnrank(new U128(0, 0), -1), ErrorKind::INVALID_INPUT, 'length');
reject(fn () => C::nextIntegerPartition([1, 2]), ErrorKind::INVALID_INPUT, 'parts');
reject(fn () => C::nextIntegerPartition([PHP_INT_MAX]), ErrorKind::INVALID_INPUT, 'parts');
reject(fn () => C::pruferEncode(1, []), ErrorKind::INVALID_INPUT, 'n');
reject(fn () => U128::from('340282366920938463463374607431768211456'), ErrorKind::INVALID_INPUT, 'rank');
reject(fn () => U128::from(-1), ErrorKind::INVALID_INPUT, 'rank');

same(C::permutationRank([])->toString(), '0', 'empty rank');
same(C::grayDecode(C::grayEncode(-1)), -1, 'gray -1');
$max = '340282366920938463463374607431768211455';
same(U128::from($max)->toString(), $max, 'u128 max');
same(C::leastRotation([-1, 0]), 1, 'rotation of a high pattern');
same(C::nextIntegerPartition([]), null, 'empty partition');
$input = [2, 0, 1];
C::inverse($input);
same($input, [2, 0, 1], 'input unchanged');
same(C::inverse($input), [1, 2, 0], 'inverse');
same(C::nextCombination(4, [0, 1]), [0, 2], 'next combination');
same(C::nextCombination(4, [2, 3]), null, 'last combination');
same(C::pruferDecode([]), [0, 1], 'decode of the empty code');
$reverse = range(33, 0);
$factorial = '295232799039604140847618609643520000000';
$rank = C::permutationRank($reverse);
check($rank->hi !== 0, 'high rank word not used');
same(C::permutationUnrank($rank, 34), $reverse, 'unrank of the high rank');
same($rank->toString(), bcsub_text($factorial), 'rank of the last permutation');

/** The decimal text of 34! - 1, from the text of 34!. */
function bcsub_text(string $text): string
{
    $digits = str_split($text);
    for ($i = count($digits) - 1; $i >= 0; $i--) {
        if ($digits[$i] !== '0') {
            $digits[$i] = (string) ((int) $digits[$i] - 1);
            break;
        }
        $digits[$i] = '9';
    }
    return ltrim(implode('', $digits), '0');
}
echo "errors and edges ok\n";
