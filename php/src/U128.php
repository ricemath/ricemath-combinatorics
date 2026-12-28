<?php

declare(strict_types=1);

namespace RiceMath\Combinatorics;

/** An unsigned 128-bit integer: value = hi * 2^64 + lo. Both words are 64-bit patterns. */
final readonly class U128
{
    public function __construct(public int $lo, public int $hi)
    {
    }

    /** Make a value from a non-negative integer or from decimal text. */
    public static function from(int|string $value): self
    {
        $text = (string) $value;
        if ($text === '' || !ctype_digit($text)) {
            throw new CombinatoricsException(ErrorKind::INVALID_INPUT, 'rank', 'not a non-negative whole number');
        }
        $limbs = [0, 0, 0, 0];
        foreach (str_split($text) as $digit) {
            $carry = (int) $digit;
            for ($i = 0; $i < 4; $i++) {
                $x = $limbs[$i] * 10 + $carry;
                $limbs[$i] = $x & 0xFFFFFFFF;
                $carry = $x >> 32;
            }
            if ($carry !== 0) {
                throw new CombinatoricsException(ErrorKind::INVALID_INPUT, 'rank', 'more than 128 bits');
            }
        }
        return new self($limbs[0] | ($limbs[1] << 32), $limbs[2] | ($limbs[3] << 32));
    }

    /** The decimal text of the value. */
    public function toString(): string
    {
        $limbs = [$this->lo & 0xFFFFFFFF, ($this->lo >> 32) & 0xFFFFFFFF,
            $this->hi & 0xFFFFFFFF, ($this->hi >> 32) & 0xFFFFFFFF];
        $out = '';
        do {
            $rest = 0;
            for ($i = 3; $i >= 0; $i--) {
                $x = ($rest << 32) | $limbs[$i];
                $limbs[$i] = intdiv($x, 1000000000);
                $rest = $x % 1000000000;
            }
            $zero = $limbs[0] === 0 && $limbs[1] === 0 && $limbs[2] === 0 && $limbs[3] === 0;
            $out = ($zero ? (string) $rest : str_pad((string) $rest, 9, '0', STR_PAD_LEFT)) . $out;
        } while (!$zero);
        return $out;
    }

    public function __toString(): string
    {
        return $this->toString();
    }
}
