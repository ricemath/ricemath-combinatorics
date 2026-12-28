import Foundation
import XCTest

@testable import RiceMathCombinatorics

/// The root of the repository: this file is at swift/tests/RiceMathCombinatoricsTests/.
private let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

private func read(_ path: String) throws -> String {
    try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
}

private func camel(_ name: String) -> String {
    let parts = name.split(separator: "_").map(String.init)
    return parts.enumerated().map { $0.offset == 0 ? $0.element : $0.element.capitalized }.joined()
}

private func headerNames() throws -> [String] {
    let header = try read("capi/include/ricemath_combinatorics.h")
    let regex = try NSRegularExpression(pattern: #"int32_t rm_combinatorics_(\w+)\("#)
    let range = NSRange(header.startIndex..., in: header)
    return regex.matches(in: header, range: range).compactMap { match in
        Range(match.range(at: 1), in: header).map { String(header[$0]) }
    }
}

private func ints(_ text: String) -> [Int] {
    text.isEmpty ? [] : text.split(separator: ",", omittingEmptySubsequences: false).map { Int($0)! }
}

private func words(_ text: String) -> [UInt64] {
    text.isEmpty ? [] : text.split(separator: ",", omittingEmptySubsequences: false).map { UInt64($0)! }
}

private func join<T>(_ items: [T]) -> String { items.map { "\($0)" }.joined(separator: ",") }

private func rank(_ text: String) -> Rank { Rank(decimal: text)! }

private func normalized(_ edges: [Int]) -> [String] {
    stride(from: 0, to: edges.count, by: 2)
        .map { "\(min(edges[$0], edges[$0 + 1]))-\(max(edges[$0], edges[$0 + 1]))" }
        .sorted()
}

final class CombinatoricsTests: XCTestCase {
    func testCoverage() throws {
        let names = try headerNames()
        XCTAssertFalse(names.isEmpty, "no function found in the C headers")
        let sources = root.appendingPathComponent("swift/Sources/RiceMathCombinatorics")
        var wrapper = ""
        for file in try FileManager.default.contentsOfDirectory(atPath: sources.path) where file.hasSuffix(".swift") {
            wrapper += try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
        }
        var listed = Set<String>()
        for line in try read("swift/not-in-this-package.tsv").split(separator: "\n") where !line.hasPrefix("#") && !line.isEmpty {
            let columns = line.split(separator: "\t", omittingEmptySubsequences: false)
            XCTAssertEqual(columns.count, 2, "bad line in not-in-this-package.tsv: \(line)")
            if columns.count == 2 {
                XCTAssertFalse(columns[1].isEmpty, "no reason for \(columns[0])")
                listed.insert(String(columns[0]))
            }
        }
        let page = try read("swift/README.md")
        for name in names {
            let called = wrapper.contains("rm_combinatorics_\(name)(")
            XCTAssertTrue(called || listed.contains(name), "Missing wrapper and no reason line: \(name)")
            if called {
                XCTAssertTrue(page.contains("`\(camel(name))("), "Missing page line: \(camel(name))")
            }
        }
        for name in listed { XCTAssertTrue(names.contains(name), "unknown function in not-in-this-package.tsv: \(name)") }
        print("coverage ok: \(names.count) C functions, \(listed.count) not in this package")
    }

    func testReplay() throws {
        let lines = try read("tests/fixtures/values.tsv").split(separator: "\n", omittingEmptySubsequences: false)
        var checked = 0
        var rows = Set<String>()
        func eq<T: Equatable>(_ got: T, _ want: T, _ line: String = "") {
            XCTAssertEqual(got, want, line)
            checked += 1
        }
        for line in lines.dropFirst(2) where !line.isEmpty {
            let row = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            let a = row[1]
            let v = row[3]
            let args = a.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            rows.insert(row[0])
            switch row[0] {
            case "permutation_rank":
                let p = ints(a)
                eq(try Combinatorics.permutationRank(p).description, v)
                eq(join(try Combinatorics.permutationUnrank(rank(v), size: p.count)), a)
            case "inverse":
                eq(join(try Combinatorics.inverse(ints(a))), v)
            case "inversions":
                eq(String(try Combinatorics.inversions(ints(a))), v)
                eq(try Combinatorics.isEven(ints(a)), UInt128(v)! % 2 == 0)
            case "cycle_type":
                eq(join(try Combinatorics.cycleType(ints(a))), v)
            case "order":
                eq(try Combinatorics.order(ints(a)).description, v)
            case "compose":
                eq(join(try Combinatorics.compose(ints(args[0]), ints(args[1]))), v)
            case "combination_rank":
                let n = Int(args[0])!
                let p = ints(args[1])
                eq(try Combinatorics.combinationRank(n: n, items: p).description, v)
                eq(join(try Combinatorics.combinationUnrank(n: n, rank: rank(v), k: p.count)), args[1])
                let next = try Combinatorics.nextCombination(n: n, items: p)
                do {
                    let following = Rank(UInt128(v)! + 1)
                    eq(join(try Combinatorics.combinationUnrank(n: n, rank: following, k: p.count)), join(next ?? [-1]))
                } catch let error as CombinatoricsError {
                    XCTAssertNil(next)
                    eq(error.kind, .invalidInput)
                }
            case "gray_encode":
                let value = UInt64(a)!
                let code = try Combinatorics.grayEncode(value)
                eq(String(code), v)
                eq(try Combinatorics.grayDecode(code), value)
            case "set_partition_rank":
                let p = ints(a)
                eq(try Combinatorics.setPartitionRank(p).description, v)
                eq(join(try Combinatorics.setPartitionUnrank(rank(v), size: p.count)), a)
                let next = try Combinatorics.nextSetPartition(p)
                do {
                    let following = Rank(UInt128(v)! + 1)
                    eq(join(try Combinatorics.setPartitionUnrank(following, size: p.count)), join(next ?? [-1]))
                } catch let error as CombinatoricsError {
                    XCTAssertNil(next)
                    eq(error.kind, .invalidInput)
                }
            case "necklace_count":
                eq(try Combinatorics.necklaceCount(length: Int(args[0])!, symbols: Int(args[1])!).description, v)
            case "bracelet_count":
                eq(try Combinatorics.braceletCount(length: Int(args[0])!, symbols: Int(args[1])!).description, v)
            case "least_rotation":
                eq(String(try Combinatorics.leastRotation(words(a))), v)
            case "prufer_encode":
                let p = ints(args[1])
                let code = try Combinatorics.pruferEncode(n: Int(args[0])!, edges: p)
                eq(join(code), v)
                eq(normalized(try Combinatorics.pruferDecode(code)), normalized(p))
            case "next_permutation":
                var seen: [String] = []
                var p: [UInt64]? = words(a)
                while let current = p {
                    seen.append(join(current))
                    p = try Combinatorics.nextPermutation(current)
                    XCTAssertLessThan(seen.count, 10001, "Nonterminating successor")
                    if seen.count > 10000 { break }
                }
                eq(seen.joined(separator: "|"), v)
            case "integer_partitions":
                var seen: [String] = []
                var p: [Int]? = [Int(a)!]
                while let current = p {
                    seen.append(join(current))
                    p = try Combinatorics.nextIntegerPartition(current)
                    if seen.count > 10000 { XCTFail("Nonterminating successor"); break }
                }
                eq(seen.joined(separator: "|"), v)
            case "necklaces":
                var seen: [String] = []
                var p: [Int]? = [Int](repeating: 0, count: Int(args[0])!)
                while let current = p {
                    seen.append(join(current))
                    p = try Combinatorics.nextNecklace(current, alphabetSize: Int(args[1])!)
                    if seen.count > 10000 { XCTFail("Nonterminating successor"); break }
                }
                eq(seen.joined(separator: "|"), v)
            default:
                XCTFail("Unknown fixture: \(row[0])")
            }
        }
        XCTAssertGreaterThanOrEqual(checked, 1000, "Too few fixture checks")
        // A function that no fixture row covers is named here. It is not a failure.
        let covered: [String: [String]] = [
            "permutation_rank": ["permutation_rank", "permutation_unrank"],
            "inverse": ["inverse"], "inversions": ["inversions", "is_even"],
            "cycle_type": ["cycle_type"], "order": ["order"], "compose": ["compose"],
            "combination_rank": ["combination_rank", "combination_unrank", "next_combination"],
            "gray_encode": ["gray_encode", "gray_decode"],
            "set_partition_rank": ["set_partition_rank", "set_partition_unrank", "next_set_partition"],
            "necklace_count": ["necklace_count"], "bracelet_count": ["bracelet_count"],
            "least_rotation": ["least_rotation"], "prufer_encode": ["prufer_encode", "prufer_decode"],
            "next_permutation": ["next_permutation"], "integer_partitions": ["next_integer_partition"],
            "necklaces": ["next_necklace"],
        ]
        let replayed = Set(rows.flatMap { covered[$0] ?? [] })
        for name in try headerNames() where !replayed.contains(name) {
            print("no replay data: \(name): the fixture file has no row for this function")
        }
        print("replay ok: \(checked) exact fixture checks (the library has no float calls)")
    }

    private func reject(_ kind: ErrorKind, _ name: String, _ action: () throws -> Void, line: UInt = #line) {
        do {
            try action()
            XCTFail("Expected error", line: line)
        } catch let error as CombinatoricsError {
            XCTAssertEqual(error.kind, kind, line: line)
            XCTAssertEqual(error.name, name, line: line)
            XCTAssertFalse(error.reason.isEmpty, line: line)
            XCTAssertTrue(error.description.contains(error.reason), line: line)
        } catch {
            XCTFail("Wrong error type: \(error)", line: line)
        }
    }

    func testErrorsAndEdges() throws {
        reject(.invalidInput, "permutation") { _ = try Combinatorics.permutationRank([0, 0]) }
        reject(.length, "q") { _ = try Combinatorics.compose([0, 1], [0]) }
        reject(.invalidInput, "rank") { _ = try Combinatorics.permutationUnrank(Rank(low: 1, high: 0), size: 0) }
        reject(.overflow, "necklace_count") { _ = try Combinatorics.necklaceCount(length: 100, symbols: 100) }
        reject(.invalidInput, "size") { _ = try Combinatorics.nextCombination(n: -1, items: []) }
        reject(.invalidInput, "size") { _ = try Combinatorics.nextNecklace([], alphabetSize: -1) }
        reject(.invalidInput, "length") { _ = try Combinatorics.permutationUnrank(Rank(low: 0, high: 0), size: -1) }
        reject(.invalidInput, "parts") { _ = try Combinatorics.nextIntegerPartition([1, 2]) }
        reject(.invalidInput, "parts") { _ = try Combinatorics.nextIntegerPartition([Int.max]) }
        reject(.invalidInput, "n") { _ = try Combinatorics.pruferEncode(n: 1, edges: []) }
        XCTAssertEqual(try Combinatorics.permutationRank([]).description, "0")
        XCTAssertEqual(try Combinatorics.grayDecode(try Combinatorics.grayEncode(UInt64.max)), UInt64.max)
        XCTAssertEqual(Rank(UInt128.max).description, "340282366920938463463374607431768211455")
        XCTAssertNil(Rank(decimal: "340282366920938463463374607431768211456"))
        XCTAssertEqual(try Combinatorics.leastRotation([UInt64.max, 0]), 1)
        XCTAssertEqual(try Combinatorics.leastRotation([]), 0)
        XCTAssertNil(try Combinatorics.nextIntegerPartition([]))
        let input = [2, 0, 1]
        XCTAssertEqual(try Combinatorics.inverse(input), [1, 2, 0])
        XCTAssertEqual(input, [2, 0, 1])
        XCTAssertEqual(try Combinatorics.nextCombination(n: 4, items: [0, 1]), [0, 2])
        XCTAssertNil(try Combinatorics.nextCombination(n: 4, items: [2, 3]))
        XCTAssertEqual(try Combinatorics.pruferDecode([]), [0, 1])
        var factorial = UInt128(1)
        let reverse = (0..<34).map { 33 - $0 }
        for i in 1...34 { factorial *= UInt128(i) }
        let last = try Combinatorics.permutationRank(reverse)
        XCTAssertEqual(last.value, factorial - 1)
        XCTAssertNotEqual(last.high, 0, "High rank word was not exercised")
        XCTAssertEqual(try Combinatorics.permutationUnrank(last, size: 34), reverse)
    }

    func testFourThreads() async throws {
        let failures = await withTaskGroup(of: Int.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    var bad = 0
                    for _ in 0..<200 {
                        if (try? Combinatorics.permutationRank([2, 0, 1]).description) != "4" { bad += 1 }
                        if (try? Combinatorics.inverse([1, 2, 0])) != [2, 0, 1] { bad += 1 }
                        do {
                            _ = try Combinatorics.permutationRank([0, 0])
                            bad += 1
                        } catch let error as CombinatoricsError {
                            if error.name != "permutation" { bad += 1 }
                        } catch { bad += 1 }
                    }
                    return bad
                }
            }
            return await group.reduce(0, +)
        }
        XCTAssertEqual(failures, 0)
    }
}
