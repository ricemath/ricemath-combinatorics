package com.ricemath.combinatorics;

import java.nio.file.Files;
import java.nio.file.Path;
import java.lang.reflect.Modifier;
import java.util.Arrays;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.Executors;
import java.util.regex.Pattern;
import java.math.BigInteger;
import static com.ricemath.combinatorics.Combinatorics.*;

/** Offline fixture, coverage, error, page and concurrency checks. */
public final class Replay {
    private Replay() { }
    private static int checked;
    private static long[] list(String text) {
        return text.isEmpty() ? new long[0]
            : Arrays.stream(text.split(",")).mapToLong(Long::parseUnsignedLong).toArray();
    }
    private static String join(long[] items) {
        return String.join(",", Arrays.stream(items).mapToObj(Long::toUnsignedString).toList());
    }
    private static void eq(Object got, Object want) {
        if (!got.toString().equals(want.toString())) {
            throw new AssertionError(got + " != " + want);
        }
        checked++;
    }
    private static U128 rank(String text) { return U128.from(new BigInteger(text)); }
    private static String normalized(long[] edges) {
        var pairs = new ArrayList<String>();
        for (int i = 0; i < edges.length; i += 2) {
            pairs.add(Math.min(edges[i], edges[i + 1]) + "-" + Math.max(edges[i], edges[i + 1]));
        }
        pairs.sort(String::compareTo);
        return pairs.toString();
    }
    private static void coverage() throws Exception {
        String header = Files.readString(Path.of("capi/include/ricemath_combinatorics.h"));
        String page = Files.readString(Path.of("java/README.md"));
        var matcher = Pattern.compile("int32_t rm_combinatorics_(\\w+)\\(").matcher(header);
        Set<String> methods = new HashSet<>();
        for (var method : Combinatorics.class.getDeclaredMethods()) {
            if (Modifier.isPublic(method.getModifiers())) methods.add(method.getName());
        }
        int count = 0;
        while (matcher.find()) {
            String name = matcher.group(1);
            var camel = Pattern.compile("_(.)").matcher(name);
            String method = camel.replaceAll(m -> m.group(1).toUpperCase(java.util.Locale.ROOT));
            if (!methods.contains(method) && !page.contains("Unsupported: `" + name + "`:")) {
                throw new AssertionError("Missing method: " + name);
            }
            if (!page.contains("`" + method + "(")) throw new AssertionError("Missing page: " + method);
            count++;
        }
        eq(count, 24);
        if (!page.contains("<!-- user-page -->") || !page.contains("```text")
                || !page.contains("catch (CombinatoricsException")) throw new AssertionError("Incomplete page");
        System.out.println("coverage ok: " + count + " C functions");
    }
    private static void fixtures() throws Exception {
        var lines = Files.readAllLines(Path.of("tests/fixtures/values.tsv"));
        for (String line : lines.subList(2, lines.size())) {
            String[] row = line.split("\t", -1);
            String a = row[1], v = row[3];
            String[] args = a.split(";", -1);
            long[] p;
            switch (row[0]) {
                case "permutation_rank" -> {
                    p = list(a); eq(permutationRank(p), v);
                    eq(join(permutationUnrank(rank(v), p.length)), a);
                }
                case "inverse" -> eq(join(inverse(list(a))), v);
                case "inversions" -> {
                    eq(Long.toUnsignedString(inversions(list(a))), v);
                    eq(isEven(list(a)), new BigInteger(v).mod(BigInteger.TWO).signum() == 0);
                }
                case "cycle_type" -> eq(join(cycleType(list(a))), v);
                case "order" -> eq(order(list(a)), v);
                case "compose" -> eq(join(compose(list(args[0]), list(args[1]))), v);
                case "combination_rank" -> {
                    long n = Long.parseLong(args[0]); p = list(args[1]);
                    eq(combinationRank(n, p), v);
                    eq(join(combinationUnrank(n, rank(v), p.length)), args[1]);
                    long[] next = nextCombination(n, p);
                    BigInteger following = new BigInteger(v).add(BigInteger.ONE);
                    try { eq(join(combinationUnrank(n, U128.from(following), p.length)), join(next)); }
                    catch (CombinatoricsException e) {
                        if (next != null || e.kind() != CombinatoricsException.Kind.INVALID_INPUT) throw e;
                    }
                }
                case "gray_encode" -> {
                    long value = Long.parseUnsignedLong(a), code = grayEncode(value);
                    eq(Long.toUnsignedString(code), v); eq(grayDecode(code), value);
                }
                case "set_partition_rank" -> {
                    p = list(a); eq(setPartitionRank(p), v);
                    eq(join(setPartitionUnrank(rank(v), p.length)), a);
                    long[] next = nextSetPartition(p);
                    try { eq(join(setPartitionUnrank(U128.from(new BigInteger(v).add(BigInteger.ONE)), p.length)), join(next)); }
                    catch (CombinatoricsException e) {
                        if (next != null || e.kind() != CombinatoricsException.Kind.INVALID_INPUT) throw e;
                    }
                }
                case "necklace_count" -> eq(necklaceCount(Long.parseLong(args[0]), Long.parseLong(args[1])), v);
                case "bracelet_count" -> eq(braceletCount(Long.parseLong(args[0]), Long.parseLong(args[1])), v);
                case "least_rotation" -> eq(leastRotation(list(a)), v);
                case "prufer_encode" -> {
                    p = list(args[1]); long[] code = pruferEncode(Integer.parseInt(args[0]), p);
                    eq(join(code), v); eq(normalized(pruferDecode(code)), normalized(p));
                }
                case "next_permutation", "integer_partitions", "necklaces" -> {
                    p = switch (row[0]) {
                        case "next_permutation" -> list(a);
                        case "integer_partitions" -> new long[]{Long.parseLong(a)};
                        default -> new long[Integer.parseInt(args[0])];
                    };
                    var seen = new ArrayList<String>();
                    while (p != null) {
                        seen.add(join(p));
                        p = switch (row[0]) {
                            case "next_permutation" -> nextPermutation(p);
                            case "integer_partitions" -> nextIntegerPartition(p);
                            default -> nextNecklace(Long.parseLong(args[1]), p);
                        };
                        if (seen.size() > 10000) throw new AssertionError("Nonterminating successor");
                    }
                    eq(String.join("|", seen), v);
                }
                default -> throw new AssertionError("Unknown fixture: " + row[0]);
            }
        }
        if (checked < 1000) throw new AssertionError("Too few fixture checks");
        System.out.println("replay ok: " + checked + " exact fixture checks");
    }
    private static void reject(Runnable action, CombinatoricsException.Kind kind, String name) {
        try { action.run(); throw new AssertionError("Expected error"); }
        catch (CombinatoricsException e) {
            eq(e.kind(), kind); eq(e.name(), name);
            if (e.reason().isEmpty() || !e.getMessage().contains(kind.toString())
                    || !e.getMessage().contains(e.reason())) throw new AssertionError(e);
        }
    }
    private static void errorsAndEdges() {
        reject(() -> permutationRank(new long[]{0, 0}), CombinatoricsException.Kind.INVALID_INPUT, "permutation");
        reject(() -> compose(new long[]{0, 1}, new long[]{0}), CombinatoricsException.Kind.LENGTH, "q");
        reject(() -> permutationUnrank(U128.from(BigInteger.ONE), 0), CombinatoricsException.Kind.INVALID_INPUT, "rank");
        reject(() -> necklaceCount(100, 100), CombinatoricsException.Kind.OVERFLOW, "necklace_count");
        eq(permutationRank(new long[0]), "0");
        eq(grayDecode(grayEncode(-1L)), -1L);
        eq(U128.from(BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE)).toString(),
            BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE).toString());
        eq(leastRotation(new long[]{-1L, 0}), 1);
        eq(join(nextIntegerPartition(new long[0]) == null ? new long[0] : new long[]{1}), "");
        long[] input = {2, 0, 1}; inverse(input); eq(join(input), "2,0,1");
        eq(join(inverse(input)), "1,2,0");
        eq(join(nextCombination(4, new long[]{0, 1})), "0,2");
        if (nextCombination(4, new long[]{2, 3}) != null) throw new AssertionError();
        BigInteger factorial = BigInteger.ONE;
        long[] reverse = new long[34];
        for (int i = 0; i < reverse.length; i++) {
            reverse[i] = reverse.length - i - 1;
            factorial = factorial.multiply(BigInteger.valueOf(i + 1L));
        }
        U128 lastRank = permutationRank(reverse);
        eq(lastRank.value(), factorial.subtract(BigInteger.ONE));
        if (lastRank.hi() == 0) throw new AssertionError("High rank word was not exercised");
        eq(join(permutationUnrank(lastRank, reverse.length)), join(reverse));
        reject(() -> U128.from(BigInteger.ONE.shiftLeft(128)), CombinatoricsException.Kind.INVALID_INPUT, "rank");
        reject(() -> U128.from(BigInteger.valueOf(-1)), CombinatoricsException.Kind.INVALID_INPUT, "rank");
        reject(() -> nextCombination(-1, new long[0]), CombinatoricsException.Kind.INVALID_INPUT, "size");
        reject(() -> nextNecklace(-1, new long[0]), CombinatoricsException.Kind.INVALID_INPUT, "size");
        reject(() -> permutationUnrank(new U128(0, 0), -1), CombinatoricsException.Kind.INVALID_INPUT, "length");
        reject(() -> nextIntegerPartition(new long[]{1, 2}), CombinatoricsException.Kind.INVALID_INPUT, "parts");
        reject(() -> nextIntegerPartition(new long[]{Long.MAX_VALUE}), CombinatoricsException.Kind.INVALID_INPUT, "parts");
        reject(() -> pruferEncode(1, new long[0]), CombinatoricsException.Kind.INVALID_INPUT, "n");
        eq(join(pruferDecode(new long[0])), "0,1");
        System.out.println("errors and edges ok");
    }
    private static void threads() throws Exception {
        try (var pool = Executors.newFixedThreadPool(4)) {
            var jobs = new ArrayList<java.util.concurrent.Callable<Void>>();
            for (int t = 0; t < 4; t++) jobs.add(() -> {
                for (int i = 0; i < 200; i++) {
                    if (!permutationRank(new long[]{2, 0, 1}).toString().equals("4")) throw new AssertionError();
                    if (!Arrays.equals(inverse(new long[]{1, 2, 0}), new long[]{2, 0, 1})) throw new AssertionError();
                    try { permutationRank(new long[]{0, 0}); throw new AssertionError(); }
                    catch (CombinatoricsException e) {
                        if (!e.name().equals("permutation")) throw new AssertionError(e);
                    }
                }
                return null;
            });
            for (var result : pool.invokeAll(jobs)) result.get();
        }
        System.out.println("four threads ok");
    }
    /** Run all checks. @param args unused @throws Exception if a check fails */
    public static void main(String[] args) throws Exception {
        coverage(); fixtures(); errorsAndEdges(); threads();
    }
}
