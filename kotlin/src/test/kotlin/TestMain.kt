import com.ricemath.combinatorics.kotlin.Combinatorics as K
import com.ricemath.combinatorics.kotlin.CombinatoricsException
import com.ricemath.combinatorics.kotlin.Rank
import java.io.File
import java.math.BigInteger

private var checked = 0

private fun list(text: String): LongArray =
    if (text.isEmpty()) LongArray(0) else text.split(",").map { java.lang.Long.parseUnsignedLong(it) }.toLongArray()

private fun join(items: LongArray?): String = items!!.joinToString(",") { java.lang.Long.toUnsignedString(it) }

private fun eq(got: Any?, want: Any?) {
    if (got.toString() != want.toString()) throw AssertionError("$got != $want")
    checked++
}

private fun rank(text: String): Rank = Rank.of(BigInteger(text))

private fun normalized(edges: LongArray): String {
    val pairs = (edges.indices step 2).map { minOf(edges[it], edges[it + 1]).toString() + "-" + maxOf(edges[it], edges[it + 1]) }
    return pairs.sorted().toString()
}

private fun camel(name: String): String =
    name.split("_").mapIndexed { i, part -> if (i == 0) part else part.replaceFirstChar { it.uppercaseChar() } }.joinToString("")

private fun headerNames(): List<String> {
    val header = File("capi/include/ricemath_combinatorics.h").readText()
    return Regex("""int32_t rm_combinatorics_(\w+)\(""").findAll(header).map { it.groupValues[1] }.toList()
}

private fun coverage() {
    val names = headerNames()
    if (names.isEmpty()) throw AssertionError("no function found in the C headers")
    val wrapper = File("kotlin/src/main/kotlin/com/ricemath/combinatorics/kotlin").walk()
        .filter { it.extension == "kt" }.joinToString("\n") { it.readText() }
    val missing = File("kotlin/not-in-this-package.tsv").readLines()
        .filter { it.isNotBlank() && !it.startsWith("#") }.map { it.split("\t") }
    for (line in missing) if (line.size != 2 || line[1].isBlank()) throw AssertionError("bad line in not-in-this-package.tsv: $line")
    val listed = missing.map { it[0] }.toSet()
    for (name in names) {
        val call = "Java." + camel(name) + "("
        if (!wrapper.contains(call) && name !in listed) throw AssertionError("Missing wrapper and no reason line: $name")
    }
    println("coverage ok: ${names.size} C functions, ${listed.size} not in this package")
}

private fun replay() {
    val lines = File("tests/fixtures/values.tsv").readLines()
    val covered = HashSet<String>()
    for (line in lines.subList(2, lines.size)) {
        val row = line.split("\t")
        val a = row[1]
        val v = row[3]
        val args = a.split(";")
        covered.add(row[0])
        when (row[0]) {
            "permutation_rank" -> {
                val p = list(a); eq(K.permutationRank(p), v)
                eq(join(K.permutationUnrank(rank(v), p.size)), a)
            }
            "inverse" -> eq(join(K.inverse(list(a))), v)
            "inversions" -> {
                eq(java.lang.Long.toUnsignedString(K.inversions(list(a))), v)
                eq(K.isEven(list(a)), BigInteger(v).mod(BigInteger.TWO).signum() == 0)
            }
            "cycle_type" -> eq(join(K.cycleType(list(a))), v)
            "order" -> eq(K.order(list(a)), v)
            "compose" -> eq(join(K.compose(list(args[0]), list(args[1]))), v)
            "combination_rank" -> {
                val n = args[0].toLong(); val p = list(args[1])
                eq(K.combinationRank(n, p), v)
                eq(join(K.combinationUnrank(n, rank(v), p.size)), args[1])
                val next = K.nextCombination(n, p)
                try {
                    eq(join(K.combinationUnrank(n, Rank.of(BigInteger(v).add(BigInteger.ONE)), p.size)), join(next))
                } catch (e: CombinatoricsException) {
                    if (next != null || e.kind() != CombinatoricsException.Kind.INVALID_INPUT) throw e
                }
            }
            "gray_encode" -> {
                val value = java.lang.Long.parseUnsignedLong(a); val code = K.grayEncode(value)
                eq(java.lang.Long.toUnsignedString(code), v); eq(K.grayDecode(code), value)
            }
            "set_partition_rank" -> {
                val p = list(a); eq(K.setPartitionRank(p), v)
                eq(join(K.setPartitionUnrank(rank(v), p.size)), a)
                val next = K.nextSetPartition(p)
                try {
                    eq(join(K.setPartitionUnrank(Rank.of(BigInteger(v).add(BigInteger.ONE)), p.size)), join(next))
                } catch (e: CombinatoricsException) {
                    if (next != null || e.kind() != CombinatoricsException.Kind.INVALID_INPUT) throw e
                }
            }
            "necklace_count" -> eq(K.necklaceCount(args[0].toLong(), args[1].toLong()), v)
            "bracelet_count" -> eq(K.braceletCount(args[0].toLong(), args[1].toLong()), v)
            "least_rotation" -> eq(K.leastRotation(list(a)), v)
            "prufer_encode" -> {
                val p = list(args[1]); val code = K.pruferEncode(args[0].toInt(), p)
                eq(join(code), v); eq(normalized(K.pruferDecode(code)), normalized(p))
            }
            "next_permutation", "integer_partitions", "necklaces" -> {
                var p: LongArray? = when (row[0]) {
                    "next_permutation" -> list(a)
                    "integer_partitions" -> longArrayOf(a.toLong())
                    else -> LongArray(args[0].toInt())
                }
                val seen = ArrayList<String>()
                while (p != null) {
                    seen.add(join(p))
                    p = when (row[0]) {
                        "next_permutation" -> K.nextPermutation(p)
                        "integer_partitions" -> K.nextIntegerPartition(p)
                        else -> K.nextNecklace(p, args[1].toLong())
                    }
                    if (seen.size > 10000) throw AssertionError("Nonterminating successor")
                }
                eq(seen.joinToString("|"), v)
            }
            else -> throw AssertionError("Unknown fixture: ${row[0]}")
        }
    }
    if (checked < 1000) throw AssertionError("Too few fixture checks: $checked")
    val noData = headerNames().filter { it !in covered }
    println("replay ok: $checked exact checks; the C library has no float or double forms, so no float replay")
    println("no own replay rows (checked only in a chain, or not at all): " + (if (noData.isEmpty()) "none" else noData.joinToString(", ")))
}

private fun reject(kind: CombinatoricsException.Kind, name: String, action: () -> Unit) {
    try {
        action()
        throw IllegalStateException("Expected error")
    } catch (e: CombinatoricsException) {
        eq(e.kind(), kind); eq(e.name(), name)
        if (e.reason().isEmpty() || !e.message!!.contains(kind.toString()) || !e.message!!.contains(e.reason())) throw AssertionError(e)
    }
}

private fun errors() {
    val bad = CombinatoricsException.Kind.INVALID_INPUT
    reject(bad, "permutation") { K.permutationRank(longArrayOf(0, 0)) }
    reject(CombinatoricsException.Kind.LENGTH, "q") { K.compose(longArrayOf(0, 1), longArrayOf(0)) }
    reject(bad, "rank") { K.permutationUnrank(Rank.of(1L), 0) }
    reject(CombinatoricsException.Kind.OVERFLOW, "necklace_count") { K.necklaceCount(100, 100) }
    reject(bad, "rank") { Rank.of(BigInteger.ONE.shiftLeft(128)) }
    reject(bad, "rank") { Rank.of(-1L) }
    reject(bad, "size") { K.nextCombination(-1, LongArray(0)) }
    reject(bad, "parts") { K.nextIntegerPartition(longArrayOf(1, 2)) }
    eq(K.permutationRank(LongArray(0)), "0")
    eq(K.grayDecode(K.grayEncode(-1L)), -1L)
    eq(K.necklaceCount(length = 3), "4")
    eq(join(K.nextNecklace(longArrayOf(0, 0, 0))), "0,0,1")
    val input = longArrayOf(2, 0, 1); K.inverse(input); eq(join(input), "2,0,1")
    eq(join(K.nextCombination(4, longArrayOf(0, 1))), "0,2")
    if (K.nextCombination(4, longArrayOf(2, 3)) != null) throw AssertionError()
    val big = Rank.of(BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE))
    eq(big.high, -1L); eq(big.low, -1L)
    println("errors ok")
}

private fun page() {
    val page = File("kotlin/README.md").readText()
    if (page.contains("<!-- package: in preparation -->")) throw AssertionError("page is marked in preparation")
    for (part in listOf("<!-- user-page -->", "## Install", "## Complete example", "## Errors", "## Functions", "## Release notes", "```kotlin", "```text")) {
        if (!page.contains(part)) throw AssertionError("page lacks: $part")
    }
    val missing = File("kotlin/not-in-this-package.tsv").readLines().filter { it.isNotBlank() && !it.startsWith("#") }.map { it.split("\t")[0] }.toSet()
    for (name in headerNames()) {
        val method = camel(name)
        if (name in missing) {
            if (!page.contains("Unsupported: `$name`:")) throw AssertionError("page lacks the reason for $name")
        } else if (!page.contains("`$method(")) throw AssertionError("page lacks function: $method")
    }
    println("page ok")
}

fun main(args: Array<String>) {
    when (args.singleOrNull()) {
        "coverage" -> coverage()
        "replay" -> replay()
        "errors" -> errors()
        "page" -> page()
        else -> throw IllegalArgumentException("usage: TestMain coverage|replay|errors|page")
    }
}
