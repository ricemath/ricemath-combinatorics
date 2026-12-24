# First release: steps of the owner

Nothing here runs by itself. The owner does each step. Do the steps for one registry in the order
given. All versions are `0.0.0` until the owner changes them.

## crates.io

Tag: `v<version>`. Workflow: `.github/workflows/release.yml`.

1. In `Cargo.toml`, set the version and remove the line `publish = false`.
2. On crates.io, add a trusted publisher for the crate `ricemath-combinatorics`: repository
   `ricemath/ricemath-combinatorics`, workflow `release.yml`, environment `crates-io`. For a new
   name, the first upload needs a normal token once; then add the trusted publisher.
3. On GitHub, create the environment `crates-io`.
4. Run `tools/gate.sh`. It must end with `GATE GREEN`. Merge the change.
5. Start the workflow `release` by hand. It runs the check job only.
6. Push the tag `v<version>`. The tag must equal `v` plus the version of `Cargo.toml`.

Check: `cargo search ricemath-combinatorics`, and open `https://crates.io/crates/ricemath-combinatorics`.
Then in an empty project run `cargo add ricemath-combinatorics` and `cargo build`.

## npm

Tag: `npm-v<version>`. Workflow: `.github/workflows/npm.yml`. Package: `@ricemath/combinatorics`.

1. In `wasm/js/package.json`, set the version and remove the line `"private": true`.
2. On npmjs.com, add a trusted publisher for the package: repository
   `ricemath/ricemath-combinatorics`, workflow `npm.yml`, environment `npm`.
3. On GitHub, create the environment `npm`.
4. Start the workflow `npm` by hand. It is a dry run: it builds, tests and runs `npm publish --dry-run`.
5. Push the tag `npm-v<version>`. The tag must equal `npm-v` plus the version of `wasm/js/package.json`.

Check: `npm view @ricemath/combinatorics version`. Then in an empty folder run
`npm install @ricemath/combinatorics` and load the module as `wasm/js/README.md` shows.

## CPAN

Tag: `perl-v<version>`. Workflow: `.github/workflows/cpan.yml`. Distribution:
`Math-RiceMath-Combinatorics`.

1. In `perl/lib/Math/RiceMath/Combinatorics.pm`, set the version.
2. On GitHub, create the environment `cpan`. CPAN has no trusted publishing. Put the PAUSE account in
   the environment as the secrets `PAUSE_USER` and `PAUSE_PASSWORD` (the only stored secrets of the
   three workflows), or upload the tarball by hand with `cpan-upload`.
3. Start the workflow `CPAN` by hand. It builds and tests the distribution and uploads nothing.
4. Push the tag `perl-v<version>`. The tag must equal `perl-v` plus the version of the distribution.

Check: `https://metacpan.org/release/Math-RiceMath-Combinatorics`. Then run
`cpanm Math::RiceMath::Combinatorics` on a clean machine.

## Go

Tag: `go/v<version>` (the module is in the folder `go/`). No workflow publishes it.

1. Make sure `ricemath.com/combinatorics?go-get=1` answers with a `go-import` meta tag that points to
   the repository and the folder `go`. Without it, `go get` cannot find the module.
2. Set the version in `go/CHANGELOG.md`. Merge the change.
3. Push the tag `go/v<version>`.

Check: `GOPROXY=https://proxy.golang.org go list -m ricemath.com/combinatorics@v<version>`, and open
`https://pkg.go.dev/ricemath.com/combinatorics`. The page shows the licence when `go/LICENSE-MIT` and
`go/LICENSE-APACHE` are in the tagged folder.
