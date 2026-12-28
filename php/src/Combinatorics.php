<?php

declare(strict_types=1);

namespace RiceMath\Combinatorics;

/**
 * Exact numbering, listing and counting of small combinatorial objects.
 * Labels, lengths, counts and ranks are dimensionless whole numbers.
 */
final class Combinatorics
{
    private const MAX_BUFFER = 1 << 26;

    private function __construct()
    {
    }

    /** @param list<int> $p @return U128 */
    public static function permutationRank(array $p): U128
    {
        return self::u128Call('permutation_rank', [self::sizes($p, 'permutation'), count($p)]);
    }

    /** @return list<int> */
    public static function permutationUnrank(U128 $rank, int $n): array
    {
        $out = self::buffer('size_t', $n, 'length');
        $word = self::word($rank);
        self::call('permutation_unrank', [$word[0], $out, $n]);
        return self::toList($out, $n);
    }

    /** @param list<int> $items 64-bit patterns. @return list<int>|null */
    public static function nextPermutation(array $items): ?array
    {
        return self::successor('next_permutation', [], $items, 'uint64_t', 'items');
    }

    /** @param list<int> $p @return list<int> */
    public static function inverse(array $p): array
    {
        $n = count($p);
        $out = self::buffer('size_t', $n, 'length');
        self::call('inverse', [self::sizes($p, 'permutation'), $n, $out, $n]);
        return self::toList($out, $n);
    }

    /** @param list<int> $p @param list<int> $q @return list<int> */
    public static function compose(array $p, array $q): array
    {
        $n = count($p);
        $out = self::buffer('size_t', $n, 'length');
        self::call('compose', [self::sizes($p, 'p'), $n, self::sizes($q, 'q'), count($q), $out, $n]);
        return self::toList($out, $n);
    }

    /** @param list<int> $p */
    public static function inversions(array $p): int
    {
        $out = self::ffi()->new('uint64_t[1]');
        self::call('inversions', [self::sizes($p, 'permutation'), count($p), $out]);
        return $out[0];
    }

    /** @param list<int> $p */
    public static function isEven(array $p): bool
    {
        $out = self::ffi()->new('int32_t[1]');
        self::call('is_even', [self::sizes($p, 'permutation'), count($p), $out]);
        return $out[0] === 1;
    }

    /** @param list<int> $p @return list<int> */
    public static function cycleType(array $p): array
    {
        $n = count($p);
        $out = self::buffer('size_t', $n, 'length');
        $count = self::ffi()->new('size_t[1]');
        self::call('cycle_type', [self::sizes($p, 'permutation'), $n, $out, $n, $count]);
        return self::toList($out, $count[0]);
    }

    /** @param list<int> $p */
    public static function order(array $p): U128
    {
        return self::u128Call('order', [self::sizes($p, 'permutation'), count($p)]);
    }

    /** @param list<int> $items */
    public static function combinationRank(int $n, array $items): U128
    {
        self::nonNegative($n, 'size');
        return self::u128Call('combination_rank', [$n, self::sizes($items, 'items'), count($items)]);
    }

    /** @return list<int> */
    public static function combinationUnrank(int $n, U128 $rank, int $k): array
    {
        self::nonNegative($n, 'size');
        $out = self::buffer('size_t', $k, 'length');
        $word = self::word($rank);
        self::call('combination_unrank', [$n, $word[0], $out, $k]);
        return self::toList($out, $k);
    }

    /** @param list<int> $items @return list<int>|null */
    public static function nextCombination(int $n, array $items): ?array
    {
        self::nonNegative($n, 'size');
        return self::successor('next_combination', [$n], $items, 'size_t', 'items');
    }

    /** The binary Gray code of a 64-bit pattern. */
    public static function grayEncode(int $value): int
    {
        $out = self::ffi()->new('uint64_t[1]');
        self::call('gray_encode', [$value, $out]);
        return $out[0];
    }

    /** The 64-bit pattern of a Gray code. */
    public static function grayDecode(int $code): int
    {
        $out = self::ffi()->new('uint64_t[1]');
        self::call('gray_decode', [$code, $out]);
        return $out[0];
    }

    /** @param list<int> $growth */
    public static function setPartitionRank(array $growth): U128
    {
        return self::u128Call('set_partition_rank', [self::sizes($growth, 'growth'), count($growth)]);
    }

    /** @return list<int> */
    public static function setPartitionUnrank(U128 $rank, int $n): array
    {
        $out = self::buffer('size_t', $n, 'length');
        $word = self::word($rank);
        self::call('set_partition_unrank', [$word[0], $out, $n]);
        return self::toList($out, $n);
    }

    /** @param list<int> $growth @return list<int>|null */
    public static function nextSetPartition(array $growth): ?array
    {
        return self::successor('next_set_partition', [], $growth, 'size_t', 'growth');
    }

    /** @param list<int> $parts Positive parts, largest first. @return list<int>|null */
    public static function nextIntegerPartition(array $parts): ?array
    {
        $total = 0;
        foreach ($parts as $part) {
            if ($part < 0 || $part > self::MAX_BUFFER) {
                throw new CombinatoricsException(ErrorKind::INVALID_INPUT, 'parts', 'a part is out of range');
            }
            $total += $part;
        }
        if ($total > self::MAX_BUFFER) {
            throw new CombinatoricsException(ErrorKind::INVALID_INPUT, 'parts', 'the sum of the parts is too large');
        }
        $buffer = self::buffer('size_t', $total, 'parts');
        foreach (array_values($parts) as $i => $part) {
            $buffer[$i] = $part;
        }
        $newLen = self::ffi()->new('size_t[1]');
        $has = self::ffi()->new('int32_t[1]');
        self::call('next_integer_partition', [$buffer, $total, count($parts), $newLen, $has]);
        return $has[0] === 0 ? null : self::toList($buffer, $newLen[0]);
    }

    /** @param list<int> $items 64-bit patterns. */
    public static function leastRotation(array $items): int
    {
        $out = self::ffi()->new('size_t[1]');
        self::call('least_rotation', [self::buffer('uint64_t', count($items), 'items', $items), count($items), $out]);
        return $out[0];
    }

    /** @param list<int> $items @return list<int>|null */
    public static function nextNecklace(int $k, array $items): ?array
    {
        self::nonNegative($k, 'size');
        return self::successor('next_necklace', [$k], $items, 'size_t', 'items');
    }

    public static function necklaceCount(int $n, int $k): U128
    {
        self::nonNegative($n, 'size');
        self::nonNegative($k, 'size');
        return self::u128Call('necklace_count', [$n, $k]);
    }

    public static function braceletCount(int $n, int $k): U128
    {
        self::nonNegative($n, 'size');
        self::nonNegative($k, 'size');
        return self::u128Call('bracelet_count', [$n, $k]);
    }

    /** @param list<int> $edges A flat list of n - 1 vertex pairs. @return list<int> */
    public static function pruferEncode(int $n, array $edges): array
    {
        self::nonNegative($n, 'n');
        $work = self::buffer('size_t', min($n, intdiv(count($edges), 2) + 1), 'n');
        $out = self::buffer('size_t', max($n - 2, 0), 'n');
        self::call('prufer_encode', [
            $n, self::sizes($edges, 'edges'), count($edges),
            $work, min($n, intdiv(count($edges), 2) + 1), $out, max($n - 2, 0),
        ]);
        return self::toList($out, max($n - 2, 0));
    }

    /** @param list<int> $code @return list<int> */
    public static function pruferDecode(array $code): array
    {
        $n = count($code);
        $work = self::buffer('size_t', $n + 2, 'code');
        $out = self::buffer('size_t', 2 * ($n + 1), 'code');
        self::call('prufer_decode', [self::sizes($code, 'code'), $n, $work, $n + 2, $out, 2 * ($n + 1)]);
        return self::toList($out, 2 * ($n + 1));
    }

    private static function ffi(): \FFI
    {
        return Library::ffi();
    }

    private static function nonNegative(int $value, string $name): void
    {
        if ($value < 0) {
            throw new CombinatoricsException(ErrorKind::INVALID_INPUT, $name, 'must not be negative');
        }
    }

    /** @param list<int> $values */
    private static function sizes(array $values, string $name): \FFI\CData
    {
        foreach ($values as $value) {
            if (!is_int($value) || $value < 0) {
                throw new CombinatoricsException(ErrorKind::INVALID_INPUT, $name, 'must hold non-negative integers');
            }
        }
        return self::buffer('size_t', count($values), $name, $values);
    }

    /** @param list<int>|null $values */
    private static function buffer(string $type, int $length, string $name, ?array $values = null): \FFI\CData
    {
        if ($length < 0 || $length > self::MAX_BUFFER) {
            throw new CombinatoricsException(ErrorKind::INVALID_INPUT, $name, 'the length is out of range');
        }
        $buffer = self::ffi()->new($type . '[' . max($length, 1) . ']');
        foreach (array_values($values ?? []) as $i => $value) {
            $buffer[$i] = $value;
        }
        return $buffer;
    }

    /** @return list<int> */
    private static function toList(\FFI\CData $buffer, int $length): array
    {
        $out = [];
        for ($i = 0; $i < $length; $i++) {
            $out[] = $buffer[$i];
        }
        return $out;
    }

    /** The cell that holds the value: keep it alive while the struct element is in use. */
    private static function word(U128 $rank): \FFI\CData
    {
        $cell = self::ffi()->new('rm_combinatorics_u128[1]');
        $cell[0]->lo = $rank->lo;
        $cell[0]->hi = $rank->hi;
        return $cell;
    }

    /** @param list<mixed> $args The arguments before `out`. */
    private static function u128Call(string $name, array $args): U128
    {
        $out = self::ffi()->new('rm_combinatorics_u128[1]');
        self::call($name, [...$args, $out]);
        return new U128($out[0]->lo, $out[0]->hi);
    }

    /**
     * @param list<int> $prefix
     * @param list<int> $items
     * @return list<int>|null
     */
    private static function successor(string $name, array $prefix, array $items, string $type, string $label): ?array
    {
        $n = count($items);
        $buffer = $type === 'size_t' ? self::sizes($items, $label) : self::buffer($type, $n, $label, $items);
        $has = self::ffi()->new('int32_t[1]');
        self::call($name, [...$prefix, $buffer, $n, $has]);
        return $has[0] === 0 ? null : self::toList($buffer, $n);
    }

    /** @param list<mixed> $args The arguments before the error detail. */
    private static function call(string $name, array $args): void
    {
        $ffi = self::ffi();
        $detail = $ffi->new('rm_combinatorics_detail[1]');
        $function = 'rm_combinatorics_' . $name;
        $status = $ffi->$function(...$args, ...[$detail]);
        if ($status === 0) {
            return;
        }
        $kind = ErrorKind::tryFrom($status) ?? ErrorKind::INTERNAL;
        throw new CombinatoricsException(
            $kind,
            \FFI::string($detail[0]->name),
            \FFI::string($detail[0]->reason),
        );
    }
}
