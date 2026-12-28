import RiceMathCombinatorics

do {
    let p = [2, 0, 1]
    print("rank = \(try Combinatorics.permutationRank(p))")
    print("inverse = \(try Combinatorics.inverse(p))")
    print("necklaces = \(try Combinatorics.necklaceCount(length: 4))")
    _ = try Combinatorics.permutationRank([0, 0])
} catch let error as CombinatoricsError {
    print("\(error.kind): \(error.name)")
}
