Status: draft for the owner. Not posted.

Before a post, the owner checks:

- The repository is public.
- The tag or commit in the install line exists.
- The venue rules were read again on the day of the post.
- The Blood version in the text is still the tested version.

## Venues

Read on 2027-01-01. Web pages were not available in this run. Do not treat the entries marked `not read in this run` as verified venues or rules.

| Venue | Link | What it is | Who may post | Posting rules | Account | Form | Read date |
|---|---|---|---|---|---|---|---|
| Blood project README | https://github.com/anomalyco/blood | Project README; any announcement venue is not established here | not read in this run | not read in this run | not read in this run | not read in this run | not read in this run |
| Blood contribution rules | https://github.com/anomalyco/blood | Contribution guidance; whether it accepts package announcements is not established here | not read in this run | not read in this run | not read in this run | not read in this run | not read in this run |
| Blood Discussions | https://github.com/anomalyco/blood/discussions | Possible discussion venue; existence and rules are not established here | not read in this run | not read in this run | not read in this run | not read in this run | not read in this run |
| Blood package list | https://github.com/anomalyco/blood | Package list named in the task; location and rules not read in this run | not read in this run | not read in this run | not read in this run | not read in this run | not read in this run |
| Blood chat or forum | not read in this run | A chat or forum, if the project links one | not read in this run | not read in this run | not read in this run | not read in this run | not read in this run |
| `blood guide packages` | local Blood 0.0.25 guide; no web link | Compiler reference for Blood packages | No posting venue | Not applicable | Not applicable | Not applicable | 2027-01-01 |

No general programming-language news venue is listed. No Blood project page was read to establish one. No venue is marked `not permitted`, because no venue rules were read.

## Announcement texts

### Short (under 280 characters)

A native Blood package for exact combinatorics: 24 computing functions for permutations, subsets, partitions, necklaces and trees. It uses `caps: []` and no C code. Tested with Blood 0.0.25. Blood is pre-alpha; this package is young. MIT or Apache-2.0.

### One paragraph

`ricemath_combinatorics` is a young native Blood package for numbering, listing and counting combinatorial objects with exact whole numbers. It has 24 computing functions, and its repository tests compare their results with the Rust library. The package declares `caps: []` and calls no C or Rust library. The `_ratio`, `_i64`, `_u` and `_propagate` number forms are not ported; no other public Rust function is absent. It is tested with Blood 0.0.25. Blood itself is pre-alpha. The package is licensed under MIT or Apache-2.0, at your option. Add it with the command below. For compiler faults, see `blood/COMPILER-BUGS.md`. For package faults, use the repository issue tracker; the current venue rules were not read in this run.

### Long text

#### Exact combinatorics in a native Blood package

`ricemath_combinatorics` numbers, lists and counts small combinatorial objects. It covers permutations, subsets, partitions, necklaces, bracelets and trees. It uses exact whole numbers. The package is written in Blood. Its manifest declares `caps: []`, and it calls no C or Rust library.

The port has 24 public computing functions. The repository tests compare the result bits for each public Rust function with the Blood implementation. The `_ratio`, `_i64`, `_u` and `_propagate` number forms are not ported because they need shared number types as a Blood package. No other public Rust function is absent. The package is tested with Blood 0.0.25. Blood is pre-alpha, and this package is young.

The package is licensed under the MIT licence or Apache Licence 2.0, at your option. Add it from the Git source with this command:

```sh
blood pkg add https://github.com/ricemath/ricemath-combinatorics.git --rev=c5d07be283e2344f170fdec6ae5d5a62e6164b66 --path=blood/combinatorics
```

For a compiler fault, see `blood/COMPILER-BUGS.md`. For a package fault, use the repository issue tracker. The issue tracker and its current posting rules were not read in this run; the owner must check them before posting.

## Source checks for the texts

- What the library does and the object families: `blood/README.md`.
- Native Blood implementation, package name, and `caps: []`: `blood/combinatorics/package.blood` and `blood/README.md`.
- No C or Rust library calls: `blood/README.md`.
- 24 public computing functions and comparison of each Rust function: `blood/README.md`, `blood/check/main.blood`, and `blood/check/cases.blood`.
- Unported number forms: the `Not in this language:` line in `blood/README.md`.
- Blood 0.0.25 test version: `blood/README.md` and `blood/PERFORMANCE.md`.
- Blood pre-alpha status: `blood/README.md`.
- Package age: `blood/README.md` identifies version 0.1.0 in its release notes.
- MIT or Apache-2.0 licence: `blood/README.md`.
- Install command: `blood/README.md`; the pinned commit exists in the local Git object database. The only listed tag is `py-v0.1.0`.
- Compiler fault route: `blood/README.md` and `blood/COMPILER-BUGS.md`.
- Package fault route: not established by the repository text read here; the issue tracker is not read in this run.

No speed claim is made. No tag or release is claimed for this package.
