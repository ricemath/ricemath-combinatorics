package com.ricemath.combinatorics;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.GroupLayout;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Exact integer combinatorics through the C library. Inputs are copied.
 * Each call has a confined arena. Calls may run on separate threads.
 * Labels, lengths and ranks have no physical unit and start at zero.
 * See the Java user page for a complete example and input rules.
 */
public final class Combinatorics {
    private Combinatorics() { }
    private static final Linker LINKER = Linker.nativeLinker();
    private static final ValueLayout SIZE = (ValueLayout) LINKER.canonicalLayouts().get("size_t");
    private static final GroupLayout UINT128 = MemoryLayout.structLayout(
        ValueLayout.JAVA_LONG.withName("lo"), ValueLayout.JAVA_LONG.withName("hi"));
    private static final SymbolLookup LIBRARY = NativeLibrary.load();
    private static final ConcurrentHashMap<String, MethodHandle> HANDLES = new ConcurrentHashMap<>();

    /** The C unsigned 128-bit struct. Each component holds unsigned 64-bit bits.
     * @param lo low bits
     * @param hi high bits
     */
    public record U128(long lo, long hi) {
        /** Convert a nonnegative integer that fits 128 bits.
         * Example: {@code U128.from(BigInteger.valueOf(4))} is the rank of [2,0,1].
         * @param value unsigned integer
         * @return its two words
         * @throws CombinatoricsException if the value does not fit
         */
        public static U128 from(BigInteger value) {
            if (value.signum() < 0 || value.bitLength() > 128) {
                throw invalid("rank", "must fit unsigned 128 bits");
            }
            return new U128(value.longValue(), value.shiftRight(64).longValue());
        }
        /** Return the exact integer. Example: {@code new U128(4, 0).value()} is 4.
         * @return nonnegative integer; this conversion has no domain errors
         */
        public BigInteger value() {
            return new BigInteger(Long.toUnsignedString(hi)).shiftLeft(64)
                .add(new BigInteger(Long.toUnsignedString(lo)));
        }
        /** Return decimal digits. Example: {@code new U128(4, 0).toString()} is "4".
         * @return unsigned decimal text; this conversion has no domain errors
         */
        @Override public String toString() { return value().toString(); }
    }

    private static CombinatoricsException invalid(String name, String reason) {
        return new CombinatoricsException(CombinatoricsException.Kind.INVALID_INPUT, name, reason);
    }
    private static Object size(long value) {
        if (value < 0 || (SIZE.byteSize() == 4 && value > 0xffff_ffffL)) {
            throw invalid("size", "must fit nonnegative size_t");
        }
        if (SIZE.byteSize() == 4) return (int) value;
        return value;
    }
    private static long readSize(MemorySegment segment, long offset) {
        return SIZE.byteSize() == 8 ? segment.get(ValueLayout.JAVA_LONG, offset)
            : Integer.toUnsignedLong(segment.get(ValueLayout.JAVA_INT, offset));
    }
    private static void writeSize(MemorySegment segment, long offset, long value) {
        size(value);
        if (SIZE.byteSize() == 8) segment.set(ValueLayout.JAVA_LONG, offset, value);
        else segment.set(ValueLayout.JAVA_INT, offset, (int) value);
    }
    private static final class Call implements AutoCloseable {
        private final Arena arena = Arena.ofConfined();
        private final MemorySegment detail = arena.allocate(132, 4);
        MemorySegment words(long[] values, boolean unsigned64) {
            long width = unsigned64 ? 8 : SIZE.byteSize();
            MemorySegment data = arena.allocate(Math.max(1, values.length * width), width);
            for (int i = 0; i < values.length; i++) {
                if (unsigned64) data.set(ValueLayout.JAVA_LONG, i * width, values[i]);
                else writeSize(data, i * width, values[i]);
            }
            return data;
        }
        MemorySegment output(int length) {
            if (length < 0) throw invalid("length", "must be nonnegative");
            return arena.allocate(Math.max(16, (long) length * SIZE.byteSize()), 8);
        }
        MemorySegment rank(U128 value) {
            MemorySegment segment = arena.allocate(UINT128);
            segment.set(ValueLayout.JAVA_LONG, 0, value.lo());
            segment.set(ValueLayout.JAVA_LONG, 8, value.hi());
            return segment;
        }
        U128 rank(MemorySegment segment) {
            return new U128(segment.get(ValueLayout.JAVA_LONG, 0), segment.get(ValueLayout.JAVA_LONG, 8));
        }
        long[] array(MemorySegment data, int length, boolean unsigned64) {
            long[] result = new long[length];
            for (int i = 0; i < length; i++) result[i] = unsigned64
                ? data.get(ValueLayout.JAVA_LONG, (long) i * 8) : readSize(data, i * SIZE.byteSize());
            return result;
        }
        // FFM needs native access; descriptors and confined buffers enforce the C contract.
        @SuppressWarnings("restricted")
        void run(String name, String signature, Object... arguments) {
            MethodHandle handle = HANDLES.computeIfAbsent(name, ignored -> {
                MemoryLayout[] layouts = new MemoryLayout[signature.length() + 1];
                for (int i = 0; i < signature.length(); i++) layouts[i] = switch (signature.charAt(i)) {
                    case 's' -> SIZE;
                    case 'u' -> ValueLayout.JAVA_LONG;
                    case 'r' -> UINT128;
                    default -> ValueLayout.ADDRESS;
                };
                layouts[signature.length()] = ValueLayout.ADDRESS;
                return LINKER.downcallHandle(LIBRARY.find("rm_combinatorics_" + name).orElseThrow(),
                    FunctionDescriptor.of(ValueLayout.JAVA_INT, layouts));
            });
            var args = new ArrayList<Object>(Arrays.asList(arguments));
            args.add(detail);
            int status;
            try { status = (int) handle.invokeWithArguments(args); }
            catch (RuntimeException | Error error) { throw error; }
            catch (Throwable error) { throw new IllegalStateException("Native call failed: " + name, error); }
            if (status != 0) {
                int kind = detail.get(ValueLayout.JAVA_INT, 0);
                CombinatoricsException.Kind[] kinds = CombinatoricsException.Kind.values();
                var selected = kind >= 1 && kind <= kinds.length ? kinds[kind - 1]
                    : CombinatoricsException.Kind.INTERNAL;
                throw new CombinatoricsException(selected, detail.asSlice(4, 32).getString(0),
                    detail.asSlice(36, 96).getString(0));
            }
        }
        @Override public void close() { arena.close(); }
    }

    private static U128 ranked(String name, long[] values) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run(name, "psp", c.words(values, false), size(values.length), out);
            return c.rank(out);
        }
    }
    private static long[] unranked(String name, U128 rank, int length) {
        try (var c = new Call()) {
            var out = c.output(length);
            c.run(name, "rps", c.rank(rank), out, size(length));
            return c.array(out, length, false);
        }
    }
    private static long scalar(String name, long[] values, boolean unsigned64, boolean bool) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run(name, "psp", c.words(values, unsigned64), size(values.length), out);
            return bool ? out.get(ValueLayout.JAVA_INT, 0)
                : name.equals("inversions") ? out.get(ValueLayout.JAVA_LONG, 0) : readSize(out, 0);
        }
    }
    private static long[] next(String name, long alphabet, long[] values, boolean unsigned64) {
        try (var c = new Call()) {
            var data = c.words(values, unsigned64);
            var more = c.output(1);
            if (name.equals("next_permutation") || name.equals("next_set_partition")) c.run(name, "psp", data, size(values.length), more);
            else c.run(name, "spsp", size(alphabet), data, size(values.length), more);
            return more.get(ValueLayout.JAVA_INT, 0) == 0 ? null : c.array(data, values.length, unsigned64);
        }
    }

    /** The lexicographic rank of a permutation of 0 through p.length minus one.
     * Example: {@code permutationRank(new long[]{2, 0, 1})} gives 4.
     * @param p permutation labels
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 permutationRank(long[] p) {
        return ranked("permutation_rank", p);
    }

    /** The permutation of n labels with the given rank.
     * Example: {@code permutationUnrank(new U128(4, 0), 3)} gives [2, 0, 1].
     * @param rank unsigned lexicographic rank
     * @param n number of labels or word length
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] permutationUnrank(U128 rank, int n) {
        return unranked("permutation_unrank", rank, n);
    }

    /** The inverse of a permutation.
     * Example: {@code inverse(new long[]{2, 0, 1})} gives [1, 2, 0].
     * @param p permutation labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] inverse(long[] p) {
        try (var c = new Call()) {
            var out = c.output(p.length);
            c.run("inverse", "psps", c.words(p, false), size(p.length), out, size(p.length));
            return c.array(out, p.length, false);
        }
    }

    /** The product with result[i] equal to p[q[i]].
     * Example: {@code compose(new long[]{1, 0}, new long[]{1, 0})} gives [0, 1].
     * @param p permutation labels
     * @param q second permutation labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] compose(long[] p, long[] q) {
        try (var c = new Call()) {
            var out = c.output(p.length);
            c.run("compose", "pspsps", c.words(p, false), size(p.length), c.words(q, false), size(q.length), out, size(p.length));
            return c.array(out, p.length, false);
        }
    }

    /** The number of inverted pairs in a permutation.
     * Example: {@code inversions(new long[]{2, 0, 1})} gives 2.
     * @param p permutation labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long inversions(long[] p) {
        return scalar("inversions", p, false, false);
    }

    /** Whether a permutation has an even inversion count.
     * Example: {@code isEven(new long[]{2, 0, 1})} gives true.
     * @param p permutation labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static boolean isEven(long[] p) {
        return scalar("is_even", p, false, true) != 0;
    }

    /** The cycle lengths of a permutation, largest first.
     * Example: {@code cycleType(new long[]{2, 0, 1})} gives [3].
     * @param p permutation labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] cycleType(long[] p) {
        try (var c = new Call()) {
            var out = c.output(p.length); var count = c.output(1);
            c.run("cycle_type", "pspsp", c.words(p, false), size(p.length), out, size(p.length), count);
            return c.array(out, Math.toIntExact(readSize(count, 0)), false);
        }
    }

    /** The least positive power of a permutation that gives the identity.
     * Example: {@code order(new long[]{2, 0, 1})} gives 3.
     * @param p permutation labels
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 order(long[] p) {
        return ranked("order", p);
    }

    /** The lexicographic rank of an increasing subset of 0 through n minus one.
     * Example: {@code combinationRank(4, new long[]{0, 2})} gives 1.
     * @param n number of labels or word length
     * @param items input labels
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 combinationRank(long n, long[] items) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run("combination_rank", "spsp", size(n), c.words(items, false), size(items.length), out);
            return c.rank(out);
        }
    }

    /** The increasing subset of k labels below n with the given rank.
     * Example: {@code combinationUnrank(4, new U128(1, 0), 2)} gives [0, 2].
     * @param n number of labels or word length
     * @param rank unsigned lexicographic rank
     * @param k subset size or positive alphabet size
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] combinationUnrank(long n, U128 rank, int k) {
        try (var c = new Call()) {
            var out = c.output(k);
            c.run("combination_unrank", "srps", size(n), c.rank(rank), out, size(k));
            return c.array(out, k, false);
        }
    }

    /** The rank of a restricted growth string with at most 25 labels.
     * Example: {@code setPartitionRank(new long[]{0, 0, 1})} gives 1.
     * @param growth restricted growth string
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 setPartitionRank(long[] growth) {
        return ranked("set_partition_rank", growth);
    }

    /** The growth string of n labels with the given rank.
     * Example: {@code setPartitionUnrank(new U128(1, 0), 3)} gives [0, 0, 1].
     * @param rank unsigned lexicographic rank
     * @param n number of labels or word length
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] setPartitionUnrank(U128 rank, int n) {
        return unranked("set_partition_unrank", rank, n);
    }

    /** The start of the least rotation of unsigned 64-bit items; zero for an empty array.
     * Example: {@code leastRotation(new long[]{2, 1, 0, 1})} gives 2.
     * @param items input labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long leastRotation(long[] items) {
        return scalar("least_rotation", items, true, false);
    }

    /** The binary Gray code of unsigned 64-bit bits.
     * Example: {@code grayEncode(0)} gives 0.
     * @param value unsigned 64-bit bits
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long grayEncode(long value) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run("gray_encode", "up", value, out);
            return out.get(ValueLayout.JAVA_LONG, 0);
        }
    }

    /** The unsigned 64-bit value of a Gray code.
     * Example: {@code grayDecode(0)} gives 0.
     * @param value unsigned 64-bit bits
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long grayDecode(long value) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run("gray_decode", "up", value, out);
            return out.get(ValueLayout.JAVA_LONG, 0);
        }
    }

    /** The number of words of length n over k symbols, up to rotation.
     * Example: {@code necklaceCount(1, 2)} gives 2.
     * @param n number of labels or word length
     * @param k subset size or positive alphabet size
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 necklaceCount(long n, long k) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run("necklace_count", "ssp", size(n), size(k), out);
            return c.rank(out);
        }
    }

    /** The number of words of length n over k symbols, up to rotation and reflection.
     * Example: {@code braceletCount(1, 2)} gives 2.
     * @param n number of labels or word length
     * @param k subset size or positive alphabet size
     * @return the exact unsigned struct
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static U128 braceletCount(long n, long k) {
        try (var c = new Call()) {
            var out = c.output(2);
            c.run("bracelet_count", "ssp", size(n), size(k), out);
            return c.rank(out);
        }
    }

    /** The next object in lexicographic order, or null at the end. The input is copied.
     * Example: {@code nextPermutation(new long[]{0, 1})} gives [1, 0].
     * @param items input labels
     * @return the result; null means no successor
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] nextPermutation(long[] items) {
        return next("next_permutation", 0, items, true);
    }

    /** The next object in lexicographic order, or null at the end. The input is copied.
     * Example: {@code nextCombination(4, new long[]{0, 1})} gives [0, 2].
     * @param n number of labels or word length
     * @param items input labels
     * @return the result; null means no successor
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] nextCombination(long n, long[] items) {
        return next("next_combination", n, items, false);
    }

    /** The next object in lexicographic order, or null at the end. The input is copied.
     * Example: {@code nextSetPartition(new long[]{0, 0, 0})} gives [0, 0, 1].
     * @param growth restricted growth string
     * @return the result; null means no successor
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] nextSetPartition(long[] growth) {
        return next("next_set_partition", 0, growth, false);
    }

    /** The next object in lexicographic order, or null at the end. The input is copied.
     * Example: {@code nextNecklace(2, new long[]{0, 0})} gives [0, 1].
     * @param k subset size or positive alphabet size
     * @param items input labels
     * @return the result; null means no successor
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] nextNecklace(long k, long[] items) {
        return next("next_necklace", k, items, false);
    }

    /** The next descending positive integer partition, or null at the end. The input is copied.
     * Example: {@code nextIntegerPartition(new long[]{3})} gives [2, 1].
     * @param parts active descending positive parts
     * @return the result; null means no successor
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] nextIntegerPartition(long[] parts) {
        long total = 0;
        long previous = Long.MAX_VALUE;
        for (long part : parts) {
            if (part <= 0 || part > previous) throw invalid("parts", "must be positive and descending");
            if (part > Integer.MAX_VALUE - total) throw invalid("parts", "capacity must fit a Java array");
            total += part;
            previous = part;
        }
        try (var c = new Call()) {
            long[] buffer = Arrays.copyOf(parts, (int) total);
            var data = c.words(buffer, false); var length = c.output(1); var more = c.output(1);
            c.run("next_integer_partition", "psspp", data, size(buffer.length), size(parts.length), length, more);
            return more.get(ValueLayout.JAVA_INT, 0) == 0 ? null : c.array(data, Math.toIntExact(readSize(length, 0)), false);
        }
    }

    /** The Pruefer code of a tree with n vertices. Edges are flat endpoint pairs.
     * Example: {@code pruferEncode(3, new long[]{0, 1, 0, 2})} gives [0].
     * @param n number of labels or word length
     * @param edges flat vertex pairs
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] pruferEncode(int n, long[] edges) {
        if (n < 2) throw invalid("n", "must be at least two");
        try (var c = new Call()) {
            var work = c.output(n); var out = c.output(n - 2);
            c.run("prufer_encode", "spspsps", size(n), c.words(edges, false), size(edges.length), work, size(n), out, size(n - 2));
            return c.array(out, n - 2, false);
        }
    }

    /** The tree edges of a Pruefer code, as flat endpoint pairs. The tree has code.length plus two vertices.
     * Example: {@code pruferDecode(new long[0])} gives [0, 1].
     * @param code Pruefer labels
     * @return the result
     * @throws CombinatoricsException if an input breaks its rule or the native result overflows
     */
    public static long[] pruferDecode(long[] code) {
        if (code.length > (Integer.MAX_VALUE / 2) - 1) throw invalid("code", "edge count must fit a Java array");
        int n = code.length + 2, length = 2 * (n - 1);
        try (var c = new Call()) {
            var work = c.output(n); var out = c.output(length);
            c.run("prufer_decode", "pspsps", c.words(code, false), size(code.length), work, size(n), out, size(length));
            return c.array(out, length, false);
        }
    }
}
