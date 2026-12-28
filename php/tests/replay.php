<?php

declare(strict_types=1);

require __DIR__ . '/bootstrap.php';

use RiceMath\Combinatorics\Combinatorics as C;
use RiceMath\Combinatorics\U128;

$checked = 0;
/** Compare as text, like the Java replay. */
function eq(mixed $got, mixed $want): void
{
    global $checked;
    check((string) $got === (string) $want, "$got != $want");
    $checked++;
}
/** @return list<int> */
function ints(string $text): array
{
    return $text === '' ? [] : array_map('intval', explode(',', $text));
}
/** @param list<int> $items */
function join_ints(array $items): string
{
    return implode(',', array_map(static fn (int $x): string => sprintf('%u', $x), $items));
}
/** @param list<int> $edges */
function normalized(array $edges): string
{
    $pairs = [];
    for ($i = 0; $i < count($edges); $i += 2) {
        $pairs[] = min($edges[$i], $edges[$i + 1]) . '-' . max($edges[$i], $edges[$i + 1]);
    }
    sort($pairs);
    return implode(' ', $pairs);
}
function rankOf(string $text): U128
{
    return U128::from($text);
}

$lines = file(dirname(__DIR__, 2) . '/tests/fixtures/values.tsv', FILE_IGNORE_NEW_LINES);
check(is_array($lines) && count($lines) > 2, 'no fixture data');
foreach (array_slice($lines, 2) as $line) {
    $row = explode("\t", $line);
    [$function, $a, , $v] = $row;
    $args = explode(';', $a);
    switch ($function) {
        case 'permutation_rank':
            $p = ints($a);
            eq(C::permutationRank($p), $v);
            eq(join_ints(C::permutationUnrank(rankOf($v), count($p))), $a);
            break;
        case 'inverse':
            eq(join_ints(C::inverse(ints($a))), $v);
            break;
        case 'inversions':
            eq(C::inversions(ints($a)), $v);
            eq(C::isEven(ints($a)) ? 'even' : 'odd', ((int) substr($v, -1)) % 2 === 0 ? 'even' : 'odd');
            break;
        case 'cycle_type':
            eq(join_ints(C::cycleType(ints($a))), $v);
            break;
        case 'order':
            eq(C::order(ints($a)), $v);
            break;
        case 'compose':
            eq(join_ints(C::compose(ints($args[0]), ints($args[1]))), $v);
            break;
        case 'combination_rank':
            $n = (int) $args[0];
            $p = ints($args[1]);
            eq(C::combinationRank($n, $p), $v);
            eq(join_ints(C::combinationUnrank($n, rankOf($v), count($p))), $args[1]);
            $next = C::nextCombination($n, $p);
            $following = U128::from(bcadd1($v));
            try {
                eq(join_ints(C::combinationUnrank($n, $following, count($p))), join_ints($next ?? []));
            } catch (RiceMath\Combinatorics\CombinatoricsException) {
                check($next === null, 'next combination after the last');
            }
            break;
        case 'gray_encode':
            $value = (int) $a === 0 && $a !== '0' ? 0 : (int) $a;
            if (!ctype_digit($a) || (strlen($a) >= 19 && $a > '9223372036854775807')) {
                $value = (int) bindec(decbin(0)); // replaced below for patterns above 2^63
                $value = unsigned_to_int($a);
            }
            $code = C::grayEncode($value);
            eq(sprintf('%u', $code), $v);
            eq(C::grayDecode($code), $value);
            break;
        case 'set_partition_rank':
            $p = ints($a);
            eq(C::setPartitionRank($p), $v);
            eq(join_ints(C::setPartitionUnrank(rankOf($v), count($p))), $a);
            $next = C::nextSetPartition($p);
            try {
                eq(join_ints(C::setPartitionUnrank(U128::from(bcadd1($v)), count($p))), join_ints($next ?? []));
            } catch (RiceMath\Combinatorics\CombinatoricsException) {
                check($next === null, 'next set partition after the last');
            }
            break;
        case 'necklace_count':
            eq(C::necklaceCount((int) $args[0], (int) $args[1]), $v);
            break;
        case 'bracelet_count':
            eq(C::braceletCount((int) $args[0], (int) $args[1]), $v);
            break;
        case 'least_rotation':
            eq(C::leastRotation(ints($a)), $v);
            break;
        case 'prufer_encode':
            $p = ints($args[1]);
            $code = C::pruferEncode((int) $args[0], $p);
            eq(join_ints($code), $v);
            eq(normalized(C::pruferDecode($code)), normalized($p));
            break;
        case 'next_permutation':
        case 'integer_partitions':
        case 'necklaces':
            $p = match ($function) {
                'next_permutation' => ints($a),
                'integer_partitions' => [(int) $a],
                default => array_fill(0, (int) $args[0], 0),
            };
            $seen = [];
            while ($p !== null) {
                $seen[] = join_ints($p);
                $p = match ($function) {
                    'next_permutation' => C::nextPermutation($p),
                    'integer_partitions' => C::nextIntegerPartition($p),
                    default => C::nextNecklace((int) $args[1], $p),
                };
                check(count($seen) <= 10000, 'a successor does not end');
            }
            eq(implode('|', $seen), $v);
            break;
        default:
            check(false, "unknown fixture: $function");
    }
}
check($checked >= 1000, "too few fixture checks: $checked");
echo "replay ok: $checked exact fixture checks (no float or double data exists; the library has no such calls)\n";

/** Add one to a decimal text. */
function bcadd1(string $text): string
{
    $digits = str_split($text);
    for ($i = count($digits) - 1; $i >= 0; $i--) {
        if ($digits[$i] !== '9') {
            $digits[$i] = (string) ((int) $digits[$i] + 1);
            return implode('', $digits);
        }
        $digits[$i] = '0';
    }
    return '1' . implode('', $digits);
}

/** The signed 64-bit pattern of an unsigned decimal text. */
function unsigned_to_int(string $text): int
{
    $u = U128::from($text);
    return $u->lo;
}
