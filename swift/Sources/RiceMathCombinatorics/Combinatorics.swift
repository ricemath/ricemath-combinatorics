import CRiceMathCombinatorics

/// The kind of an error that the C library reports.
public enum ErrorKind: Int32, Sendable, Equatable {
    case invalidInput = 1
    case length = 2
    case overflow = 3
    case nullPointer = 4
    case `internal` = 5
}

/// A rejected call: the kind, the name of the argument or function, and the reason.
public struct CombinatoricsError: Error, Sendable, Equatable, CustomStringConvertible {
    public let kind: ErrorKind
    public let name: String
    public let reason: String

    public init(kind: ErrorKind, name: String, reason: String) {
        self.kind = kind
        self.name = name
        self.reason = reason
    }

    public var description: String { "\(kind) (\(name)): \(reason)" }
}

/// A rank or a count: `value = high * 2^64 + low`.
public struct Rank: Sendable, Hashable, CustomStringConvertible {
    public let low: UInt64
    public let high: UInt64

    public init(low: UInt64, high: UInt64) {
        self.low = low
        self.high = high
    }

    public init(_ value: UInt128) {
        self.init(low: UInt64(truncatingIfNeeded: value), high: UInt64(truncatingIfNeeded: value >> 64))
    }

    /// Reads decimal text. Returns nil when the text is not a number below 2^128.
    public init?(decimal text: String) {
        guard let value = UInt128(text) else { return nil }
        self.init(value)
    }

    public var value: UInt128 { (UInt128(high) << 64) | UInt128(low) }
    public var description: String { String(value) }
}

private typealias Detail = UnsafeMutablePointer<rm_combinatorics_detail>?

private func invalid(_ name: String, _ reason: String) -> CombinatoricsError {
    CombinatoricsError(kind: .invalidInput, name: name, reason: reason)
}

private func run(_ body: (Detail) -> Int32) throws {
    var detail = rm_combinatorics_detail()
    let status = withUnsafeMutablePointer(to: &detail) { body($0) }
    if status == 0 { return }
    let name = withUnsafePointer(to: &detail.name) {
        $0.withMemoryRebound(to: CChar.self, capacity: 32) { String(cString: $0) }
    }
    let reason = withUnsafePointer(to: &detail.reason) {
        $0.withMemoryRebound(to: CChar.self, capacity: 96) { String(cString: $0) }
    }
    throw CombinatoricsError(kind: ErrorKind(rawValue: detail.kind) ?? .internal, name: name, reason: reason)
}

private func size(_ value: Int, _ name: String = "size") throws -> Int {
    if value < 0 { throw invalid(name, "must be nonnegative") }
    return value
}

/// Copies the items. An empty list gets one spare item, so the pointer is never null.
private func padded<T>(_ items: [T], _ zero: T) -> [T] { items.isEmpty ? [zero] : items }

private func sizes(_ items: [Int]) throws -> [Int] {
    for item in items where item < 0 { throw invalid("size", "must be nonnegative") }
    return padded(items, 0)
}

private func rankArgument(_ rank: Rank) -> rm_combinatorics_u128 {
    rm_combinatorics_u128(lo: rank.low, hi: rank.high)
}

private func ranked(
    _ items: [Int],
    _ body: (UnsafePointer<Int>?, Int, UnsafeMutablePointer<rm_combinatorics_u128>?, Detail) -> Int32
) throws -> Rank {
    let data = try sizes(items)
    var out = rm_combinatorics_u128(lo: 0, hi: 0)
    try run { detail in data.withUnsafeBufferPointer { body($0.baseAddress, items.count, &out, detail) } }
    return Rank(low: out.lo, high: out.hi)
}

private func unranked(
    _ length: Int,
    _ body: (UnsafeMutablePointer<Int>?, Int, Detail) -> Int32
) throws -> [Int] {
    let count = try size(length, "length")
    var out = [Int](repeating: 0, count: max(1, count))
    try run { detail in out.withUnsafeMutableBufferPointer { body($0.baseAddress, count, detail) } }
    return Array(out.prefix(count))
}

private func advance<T: BinaryInteger>(
    _ items: [T],
    _ body: (UnsafeMutablePointer<T>?, Int, UnsafeMutablePointer<Int32>?, Detail) -> Int32
) throws -> [T]? {
    var data = padded(items, 0)
    var more: Int32 = 0
    try run { detail in data.withUnsafeMutableBufferPointer { body($0.baseAddress, items.count, &more, detail) } }
    return more == 0 ? nil : Array(data.prefix(items.count))
}

/// Functions of the combinatorics library. Each one is thread safe.
public enum Combinatorics {
    /// Lexicographic rank of a permutation of `0..<p.count`.
    public static func permutationRank(_ p: [Int]) throws -> Rank {
        try ranked(p) { rm_combinatorics_permutation_rank($0, $1, $2, $3) }
    }

    /// The permutation of `size` labels at the given rank.
    public static func permutationUnrank(_ rank: Rank, size: Int) throws -> [Int] {
        try unranked(size) { rm_combinatorics_permutation_unrank(rankArgument(rank), $0, $1, $2) }
    }

    /// The inverse permutation: `result[p[i]] = i`.
    public static func inverse(_ p: [Int]) throws -> [Int] {
        let data = try sizes(p)
        return try unranked(p.count) { out, count, detail in
            data.withUnsafeBufferPointer { rm_combinatorics_inverse($0.baseAddress, p.count, out, count, detail) }
        }
    }

    /// The product `result[i] = p[q[i]]`. Both lists must have the same length.
    public static func compose(_ p: [Int], _ q: [Int]) throws -> [Int] {
        let first = try sizes(p)
        let second = try sizes(q)
        return try unranked(p.count) { out, count, detail in
            first.withUnsafeBufferPointer { a in
                second.withUnsafeBufferPointer { b in
                    rm_combinatorics_compose(a.baseAddress, p.count, b.baseAddress, q.count, out, count, detail)
                }
            }
        }
    }

    /// The number of pairs `i < j` with `p[i] > p[j]`.
    public static func inversions(_ p: [Int]) throws -> UInt64 {
        let data = try sizes(p)
        var out: UInt64 = 0
        try run { detail in data.withUnsafeBufferPointer { rm_combinatorics_inversions($0.baseAddress, p.count, &out, detail) } }
        return out
    }

    /// Whether the permutation has an even number of inversions.
    public static func isEven(_ p: [Int]) throws -> Bool {
        let data = try sizes(p)
        var out: Int32 = 0
        try run { detail in data.withUnsafeBufferPointer { rm_combinatorics_is_even($0.baseAddress, p.count, &out, detail) } }
        return out != 0
    }

    /// The cycle lengths, largest first.
    public static func cycleType(_ p: [Int]) throws -> [Int] {
        let data = try sizes(p)
        var out = [Int](repeating: 0, count: max(1, p.count))
        var count = 0
        try run { detail in
            data.withUnsafeBufferPointer { input in
                out.withUnsafeMutableBufferPointer {
                    rm_combinatorics_cycle_type(input.baseAddress, p.count, $0.baseAddress, p.count, &count, detail)
                }
            }
        }
        return Array(out.prefix(count))
    }

    /// The order of a permutation: the least positive power that gives the identity.
    public static func order(_ p: [Int]) throws -> Rank {
        try ranked(p) { rm_combinatorics_order($0, $1, $2, $3) }
    }

    /// The rank of an increasing subset of `0..<n`.
    public static func combinationRank(n: Int, items: [Int]) throws -> Rank {
        let count = try size(n)
        return try ranked(items) { rm_combinatorics_combination_rank(count, $0, $1, $2, $3) }
    }

    /// The subset of `k` items of `0..<n` at the given rank.
    public static func combinationUnrank(n: Int, rank: Rank, k: Int) throws -> [Int] {
        let count = try size(n)
        return try unranked(k) { rm_combinatorics_combination_unrank(count, rankArgument(rank), $0, $1, $2) }
    }

    /// The next subset, or nil after the last one.
    public static func nextCombination(n: Int, items: [Int]) throws -> [Int]? {
        let count = try size(n)
        _ = try sizes(items)
        return try advance(items) { rm_combinatorics_next_combination(count, $0, $1, $2, $3) }
    }

    /// The binary Gray code of a value.
    public static func grayEncode(_ value: UInt64) throws -> UInt64 {
        var out: UInt64 = 0
        try run { rm_combinatorics_gray_encode(value, &out, $0) }
        return out
    }

    /// The value of a binary Gray code.
    public static func grayDecode(_ code: UInt64) throws -> UInt64 {
        var out: UInt64 = 0
        try run { rm_combinatorics_gray_decode(code, &out, $0) }
        return out
    }

    /// The rank of a restricted growth string of at most 25 items.
    public static func setPartitionRank(_ growth: [Int]) throws -> Rank {
        try ranked(growth) { rm_combinatorics_set_partition_rank($0, $1, $2, $3) }
    }

    /// The growth string of `size` items at the given rank.
    public static func setPartitionUnrank(_ rank: Rank, size: Int) throws -> [Int] {
        try unranked(size) { rm_combinatorics_set_partition_unrank(rankArgument(rank), $0, $1, $2) }
    }

    /// The next growth string, or nil after the last one.
    public static func nextSetPartition(_ growth: [Int]) throws -> [Int]? {
        _ = try sizes(growth)
        return try advance(growth) { rm_combinatorics_next_set_partition($0, $1, $2, $3) }
    }

    /// The next integer partition, or nil after the last one. All parts are active.
    public static func nextIntegerPartition(_ parts: [Int]) throws -> [Int]? {
        var total = 0
        var previous = Int.max
        for part in parts {
            if part <= 0 || part > previous { throw invalid("parts", "must be positive and descending") }
            let (sum, overflow) = total.addingReportingOverflow(part)
            if overflow || sum > 1 << 26 { throw invalid("parts", "sum must be at most 67108864") }
            total = sum
            previous = part
        }
        var buffer = parts + [Int](repeating: 0, count: max(1, total) - parts.count + (total < parts.count ? parts.count - total : 0))
        buffer = Array(buffer.prefix(max(1, total)))
        var newLength = 0
        var more: Int32 = 0
        try run { detail in
            buffer.withUnsafeMutableBufferPointer {
                rm_combinatorics_next_integer_partition($0.baseAddress, $0.count, parts.count, &newLength, &more, detail)
            }
        }
        return more == 0 ? nil : Array(buffer.prefix(newLength))
    }

    /// The start of the least rotation of the items. Zero for an empty list.
    public static func leastRotation(_ items: [UInt64]) throws -> Int {
        let data = padded(items, 0)
        var out = 0
        try run { detail in data.withUnsafeBufferPointer { rm_combinatorics_least_rotation($0.baseAddress, items.count, &out, detail) } }
        return out
    }

    /// The next permutation in lexicographic order, or nil after the last one.
    public static func nextPermutation(_ items: [UInt64]) throws -> [UInt64]? {
        try advance(items) { rm_combinatorics_next_permutation($0, $1, $2, $3) }
    }

    /// The next necklace over `alphabetSize` symbols, or nil after the last one.
    public static func nextNecklace(_ items: [Int], alphabetSize: Int = 2) throws -> [Int]? {
        let k = try size(alphabetSize)
        _ = try sizes(items)
        return try advance(items) { rm_combinatorics_next_necklace(k, $0, $1, $2, $3) }
    }

    /// The number of necklaces of the given length over `symbols` symbols.
    public static func necklaceCount(length: Int, symbols: Int = 2) throws -> Rank {
        let n = try size(length)
        let k = try size(symbols)
        var out = rm_combinatorics_u128(lo: 0, hi: 0)
        try run { rm_combinatorics_necklace_count(n, k, &out, $0) }
        return Rank(low: out.lo, high: out.hi)
    }

    /// The number of bracelets of the given length over `symbols` symbols.
    public static func braceletCount(length: Int, symbols: Int = 2) throws -> Rank {
        let n = try size(length)
        let k = try size(symbols)
        var out = rm_combinatorics_u128(lo: 0, hi: 0)
        try run { rm_combinatorics_bracelet_count(n, k, &out, $0) }
        return Rank(low: out.lo, high: out.hi)
    }

    /// The Pruefer code of a tree with `n` vertices. `edges` is a flat list of vertex pairs.
    public static func pruferEncode(n: Int, edges: [Int]) throws -> [Int] {
        if n < 2 { throw invalid("n", "must be at least two") }
        let data = try sizes(edges)
        var work = [Int](repeating: 0, count: n)
        return try unranked(n - 2) { out, count, detail in
            data.withUnsafeBufferPointer { input in
                work.withUnsafeMutableBufferPointer {
                    rm_combinatorics_prufer_encode(n, input.baseAddress, edges.count, $0.baseAddress, n, out, count, detail)
                }
            }
        }
    }

    /// The flat edge list of the tree of a Pruefer code. The tree has `code.count + 2` vertices.
    public static func pruferDecode(_ code: [Int]) throws -> [Int] {
        if code.count > (1 << 26) { throw invalid("code", "edge count is too large") }
        let data = try sizes(code)
        let n = code.count + 2
        var work = [Int](repeating: 0, count: n)
        return try unranked(2 * (n - 1)) { out, count, detail in
            data.withUnsafeBufferPointer { input in
                work.withUnsafeMutableBufferPointer {
                    rm_combinatorics_prufer_decode(input.baseAddress, code.count, $0.baseAddress, n, out, count, detail)
                }
            }
        }
    }
}
