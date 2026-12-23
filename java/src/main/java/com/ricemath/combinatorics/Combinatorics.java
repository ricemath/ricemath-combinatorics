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
                : unsigned64 || name.equals("inversions") ? out.get(ValueLayout.JAVA_LONG, 0) : readSize(out, 0);
        }
    }
    private static long[] next(String name, long alphabet, long[] values, boolean unsigned64) {
        try (var c = new Call()) {
            var data = c.words(values, unsigned64);
            var more = c.output(1);
            if (alphabet < 0) c.run(name, "psp", data, size(values.length), more);
            else c.run(name, "spsp", size(alphabet), data, size(values.length), more);
            return more.get(ValueLayout.JAVA_INT, 0) == 0 ? null : c.array(data, values.length, unsigned64);
        }
    }
