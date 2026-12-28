package com.ricemath.combinatorics.kotlin

import com.ricemath.combinatorics.Combinatorics as Java
import java.math.BigInteger

/** The error of a rejected call. It has `kind()`, `name()` and `reason()`. */
typealias CombinatoricsException = com.ricemath.combinatorics.CombinatoricsException

/** The error kinds: INVALID_INPUT, LENGTH, OVERFLOW, NULL_POINTER and INTERNAL. */
typealias ErrorKind = com.ricemath.combinatorics.CombinatoricsException.Kind

/**
 * An exact unsigned 128-bit rank or count, as two unsigned 64-bit words.
 * The value is `high * 2^64 + low`. It has no physical unit.
 */
data class Rank(val low: Long, val high: Long = 0L) {
    /** The exact nonnegative integer of this rank. */
    val value: BigInteger get() = Java.U128(low, high).value()

    /** The decimal digits of the rank. */
    override fun toString(): String = value.toString()

    companion object {
        /**
         * Make a rank from a nonnegative integer that fits 128 bits.
         * Raises [CombinatoricsException] when the integer does not fit.
         */
        fun of(value: BigInteger): Rank = fromJava(Java.U128.from(value))

        /** Make a rank from a small nonnegative integer. */
        fun of(value: Long): Rank = of(BigInteger.valueOf(value))

        internal fun fromJava(rank: Java.U128): Rank = Rank(rank.lo(), rank.hi())
    }
}

private fun Rank.java(): Java.U128 = Java.U128(low, high)

/**
 * Exact combinatorics on permutations, subsets, set partitions, integer partitions,
 * necklaces, bracelets and trees. Each function calls the Java package and does no
 * calculation of its own. Labels, lengths and ranks have no physical unit and start at zero.
 * A rejected call raises [CombinatoricsException].
 */
object Combinatorics {
    /** The lexicographic rank of [permutation], a permutation of 0 through size - 1. */
    fun permutationRank(permutation: LongArray): Rank = Rank.fromJava(Java.permutationRank(permutation))

    /** The permutation of [size] labels that has the given [rank]. */
    fun permutationUnrank(rank: Rank, size: Int): LongArray = Java.permutationUnrank(rank.java(), size)

    /** The next lexicographic permutation of [items], or null at the end. */
    fun nextPermutation(items: LongArray): LongArray? = Java.nextPermutation(items)

    /** The inverse of [permutation]: `result[permutation[i]] = i`. */
    fun inverse(permutation: LongArray): LongArray = Java.inverse(permutation)

    /** The permutation with entries `first[second[i]]`. The lengths must match. */
    fun compose(first: LongArray, second: LongArray): LongArray = Java.compose(first, second)

    /** The number of pairs i before j with `permutation[i] > permutation[j]`. */
    fun inversions(permutation: LongArray): Long = Java.inversions(permutation)

    /** True when [permutation] has an even number of inversions. */
    fun isEven(permutation: LongArray): Boolean = Java.isEven(permutation)

    /** The cycle lengths of [permutation], largest first. */
    fun cycleType(permutation: LongArray): LongArray = Java.cycleType(permutation)

    /** The least positive power of [permutation] that gives the identity. */
    fun order(permutation: LongArray): Rank = Rank.fromJava(Java.order(permutation))

    /** The rank of the increasing subset [items] of 0 through [n] - 1. */
    fun combinationRank(n: Long, items: LongArray): Rank = Rank.fromJava(Java.combinationRank(n, items))

    /** The subset of [k] items of 0 through [n] - 1 that has the given [rank]. */
    fun combinationUnrank(n: Long, rank: Rank, k: Int): LongArray = Java.combinationUnrank(n, rank.java(), k)

    /** The next increasing subset after [items] in 0 through [n] - 1, or null at the end. */
    fun nextCombination(n: Long, items: LongArray): LongArray? = Java.nextCombination(n, items)

    /** The binary Gray code of the unsigned 64-bit bits of [value]. */
    fun grayEncode(value: Long): Long = Java.grayEncode(value)

    /** The original unsigned 64-bit bits of the Gray code [value]. */
    fun grayDecode(value: Long): Long = Java.grayDecode(value)

    /** The rank of the restricted growth string [growth]. */
    fun setPartitionRank(growth: LongArray): Rank = Rank.fromJava(Java.setPartitionRank(growth))

    /** The restricted growth string of [size] labels that has the given [rank]. */
    fun setPartitionUnrank(rank: Rank, size: Int): LongArray = Java.setPartitionUnrank(rank.java(), size)

    /** The next restricted growth string after [growth], or null at the end. */
    fun nextSetPartition(growth: LongArray): LongArray? = Java.nextSetPartition(growth)

    /** The next descending integer partition after [parts], or null at the end. */
    fun nextIntegerPartition(parts: LongArray): LongArray? = Java.nextIntegerPartition(parts)

    /** The start of the least rotation of [items]. It is zero for an empty list. */
    fun leastRotation(items: LongArray): Long = Java.leastRotation(items)

    /** The next necklace after [items] over an alphabet of [alphabetSize] symbols, or null at the end. */
    fun nextNecklace(items: LongArray, alphabetSize: Long = 2L): LongArray? = Java.nextNecklace(alphabetSize, items)

    /** The number of necklaces of [length] over [symbols] symbols. */
    fun necklaceCount(length: Long, symbols: Long = 2L): Rank = Rank.fromJava(Java.necklaceCount(length, symbols))

    /** The number of bracelets of [length] over [symbols] symbols. */
    fun braceletCount(length: Long, symbols: Long = 2L): Rank = Rank.fromJava(Java.braceletCount(length, symbols))

    /** The Pruefer code of a tree. [edges] is a flat list of [n] - 1 vertex pairs. */
    fun pruferEncode(n: Int, edges: LongArray): LongArray = Java.pruferEncode(n, edges)

    /** The flat list of tree edges that has the Pruefer [code]. */
    fun pruferDecode(code: LongArray): LongArray = Java.pruferDecode(code)
}
