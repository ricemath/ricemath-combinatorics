#!/usr/bin/env bash
# The gate: every check of the repository. Run from anywhere: nice -n 10 tools/gate.sh
# Offline on purpose: nothing here may reach the network. The last line of a green run is
# "GATE GREEN".
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.local/rlang/bin:$PATH"
[ -d "$HOME/.local/opt/gnatcheck/gate-bin" ] && PATH="$PATH:$HOME/.local/opt/gnatcheck/gate-bin"
cd "$(dirname "$0")/.."
# A review names the base commit of the change: the steps of the languages that the change does not
# touch are left out first. When a step of this shorter gate fails, the whole gate decides.
if [ "$#" -eq 0 ] && [ -n "${SKYBUILD_REVIEW_BASE:-}" ]; then
  mkdir -p target
  if python3 -I tools/gate_scope.py target/gate-scoped.sh; then
    SCOPED=$(cat target/gate-scoped.sh)
    if env -u SKYBUILD_REVIEW_BASE bash -c "$SCOPED" "$PWD/tools/gate.sh"; then exit 0; fi
    printf '\n== A step of the shorter gate failed: the whole gate runs now\n'
  fi
  unset SKYBUILD_REVIEW_BASE
fi
export CARGO_NET_OFFLINE=true
J="-j 2"

step() { printf '\n== %s\n' "$*"; }

require_tool() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "GATE FAILED: required tool $1 is missing" >&2
    exit 1
  fi
}

python3 -I tools/parts.py --write
python3 -I tools/parts.py --check
python3 -I tools/bibliography.py --write
step "basics: self-test of the checker, then the checks (files, versions, workflows, links, words, package)"
python3 -I tools/check_basics.py --self-test
python3 -I tools/check_basics.py
step "fixtures match tests/fixtures/MANIFEST (standard-library check)"
python3 -I tools/check_fixtures.py

step "spec files match the public functions (standard-library check)"
python3 -I tools/check_specs.py

step "each language folder has each function of the C header (standard-library check)"
python3 -I tools/check_language_functions.py --self-test
python3 -I tools/check_language_functions.py
step "register of sources and methods (standard-library check and its tests)"
python3 -I tools/bibliography.py --check
python3 -I tests/bibliography/test_bibliography.py

step "third-party notices: NOTICE holds the licence texts of the compiled crates (standard-library check)"
python3 -I tools/third_party_notices.py --check

step "cargo fmt --check"
cargo fmt --all --check

step "cargo clippy -D warnings"
cargo clippy --offline --locked $J --workspace --all-targets -- -D warnings

have() { command -v "$1" >/dev/null 2>&1 || { echo "SKIPPED: $1 is not installed"; return 1; }; }
step "lint standard v1"
python3 -I tools/lint/check_lints.py
python3 -I tools/lint/check_lints.py --self-test
step "C lint v1"
C_INC="-I capi/include"; C_HEADERS="capi/include/*.h"; C_FILES=$(find capi -name '*.c' 2>/dev/null | sort || true)
if [ -z "$C_FILES" ]; then echo "SKIPPED: no C files"
elif have gcc; then
  W="-Wall -Wextra -Wpedantic -Werror"
  cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
  for f in $C_FILES; do gcc -std=c99 $W -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer $C_INC -c "$f" -o /dev/null; done
  for h in $C_HEADERS; do echo "#include \"$h\"" | gcc -std=c11 $W -fsyntax-only -I . -x c -; echo "#include \"$h\"" | g++ -std=c++11 $W -fsyntax-only -I . -x c++ -; done
  if [ -f capi/tests/smoke.c ]; then gcc -std=c99 -g -fsanitize=address,undefined -fno-sanitize-recover=all $C_INC capi/tests/smoke.c target/release/lib*_capi.a -ldl -lpthread -lm -o target/release/lint-asan; target/release/lint-asan > /dev/null; fi
  if have clang-tidy; then clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet $C_FILES -- -std=c99 $C_INC; fi
  if have cppcheck; then cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet $C_INC $C_FILES; fi
fi
step "C header is generated, smoke test and documented example"
python3 -I tools/gen_capi.py --check
cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -I capi/include capi/tests/smoke.c target/release/lib*_capi.a -ldl -lpthread -lm -o target/release/c-smoke
target/release/c-smoke
gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -I capi/include capi/tests/example.c target/release/lib*_capi.a -ldl -lpthread -lm -o target/release/c-example
target/release/c-example > target/release/c-example.out
python3 -I tools/gen_capi.py --check-doc target/release/c-example.out
python3 -I tools/check_language_functions.py --exports target/release/libricemath_combinatorics_capi.so
python3 -I tools/check_c_pages.py target/release/libricemath_combinatorics_capi.a
step "parts list and pkg-config file of the C package"
SBOM_DIR=$(mktemp -d)
python3 -I tools/make_sbom.py ricemath-combinatorics-capi "$SBOM_DIR/capi.cdx.json"
python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); assert d["bomFormat"] == "CycloneDX" and d["metadata"]["component"]["name"] == "ricemath-combinatorics-capi"' "$SBOM_DIR/capi.cdx.json"
PKG_DIR="$SBOM_DIR/pkg"
mkdir -p "$PKG_DIR/include" "$PKG_DIR/lib"
cp capi/include/*.h "$PKG_DIR/include/"
cp target/release/libricemath_combinatorics_capi.so "$PKG_DIR/lib/"
python3 -I tools/c_pkg_config.py "$PKG_DIR" ricemath_combinatorics_capi
# shellcheck disable=SC2046
PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" gcc -std=c99 $(PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" pkg-config --cflags ricemath_combinatorics_capi) capi/tests/example.c $(PKG_CONFIG_PATH="$PKG_DIR/lib/pkgconfig" pkg-config --libs ricemath_combinatorics_capi) -o "$PKG_DIR/example"
LD_LIBRARY_PATH="$PKG_DIR/lib" "$PKG_DIR/example" > "$PKG_DIR/example.out"
cmp "$PKG_DIR/example.out" target/release/c-example.out
step "Fortran binding: strict compile, fixture replay and documented example"
for tool in gfortran fpm; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is not installed; Fortran checks are required"; exit 1; }
done
FORTRAN_FLAGS="-L$PWD/target/release -Wl,-rpath,$PWD/target/release -std=f2018 -Wall -Wextra -Werror -fcheck=all"
fpm test --directory fortran --compiler gfortran --flag "$FORTRAN_FLAGS"
fpm run --directory fortran --compiler gfortran --flag "$FORTRAN_FLAGS" --example rank > target/release/fortran-example.out
# Check the complete example output without depending on fpm progress messages.
python3 -I -c 'from pathlib import Path; text = Path("target/release/fortran-example.out").read_text(); assert text.splitlines().count("rank = 4") == 1, text'
step "COBOL binding: strict compile, fixture replay and documented example"
command -v cobc >/dev/null 2>&1 || { echo "ERROR: cobc is not installed; COBOL checks are required"; exit 1; }
# cobc compiles its C with COB_CC. When the caller set none, use the system gcc for the COBOL steps only.
cobol_cc_set=0
if [ -z "${COB_CC:-}" ] && [ -x /usr/bin/gcc ]; then export COB_CC=/usr/bin/gcc; cobol_cc_set=1; fi
# cobc must be GnuCOBOL 3.2 or later: GnuCOBOL 3.1 gives a wrong permutation_rank for 19 digits.
python3 -I -c 'import re, subprocess, sys; out = subprocess.run(["cobc", "--version"], capture_output=True, text=True, check=True).stdout; m = re.search(r"GnuCOBOL\)\s+(\d+)\.(\d+)", out); ok = m and (int(m.group(1)), int(m.group(2))) >= (3, 2); sys.exit(0 if ok else "ERROR: cobc must be GnuCOBOL 3.2 or later: " + out.splitlines()[0])'
# The build and the replay use the same cobc that the version check read (no PATH change here).
if ! bash cobol/tools/build.sh cobol/test/replay.cob target/release/cobol-replay -j > target/release/cobol-replay.out; then
  echo "GATE FAILED: the COBOL replay did not build or run; last lines of target/release/cobol-replay.out:" >&2
  tail -n 20 target/release/cobol-replay.out >&2
  exit 1
fi
python3 -I -c 'from pathlib import Path; text = Path("target/release/cobol-replay.out").read_text(); assert "fixture rows; all 24 functions and errors passed" in text.splitlines()[-1], text'
bash cobol/tools/build.sh cobol/example/rank.cob target/release/cobol-example -j > target/release/cobol-example.out
python3 -I -c 'from pathlib import Path; text = Path("target/release/cobol-example.out").read_text(); assert text.splitlines() == ["rank = 4"], text'
if [ "$cobol_cc_set" = 1 ]; then unset COB_CC; fi
step "Java 22 binding: strict compile, fixture replay and API docs"
for tool in javac java javadoc; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is not installed; Java checks are required"; exit 1; }
done
mkdir -p target/java-test target/java-doc
javac --release 22 -Xlint:all -Werror -d target/java-test $(find java/src -name '*.java' | sort)
JAVA_LIBRARY=$(python3 -I -c 'import pathlib, sys; name = "ricemath_combinatorics_capi.dll" if sys.platform == "win32" else "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else "libricemath_combinatorics_capi.so"; print(pathlib.Path("target/release", name).resolve())')
java --enable-native-access=ALL-UNNAMED -Dricemath.combinatorics.lib="$JAVA_LIBRARY" -cp target/java-test com.ricemath.combinatorics.Replay
java --enable-native-access=ALL-UNNAMED -cp target/java-test com.ricemath.combinatorics.Integration "$JAVA_LIBRARY" target/java-test
javadoc --release 22 -Xdoclint:all -Werror -quiet -d target/java-doc $(find java/src/main/java -name '*.java' | sort)
step "Java jar with the C library: replay from the jar with no library property"
JAVA_PLATFORM=$(java -cp target/java-test com.ricemath.combinatorics.Packaging platform)
java -cp target/java-test com.ricemath.combinatorics.Packaging
mkdir -p "target/java-jar-res/native/$JAVA_PLATFORM" target/java-jar-test
cp "$JAVA_LIBRARY" "target/java-jar-res/native/$JAVA_PLATFORM/"
bash java/tools/jar.sh target/java-jar-res target/ricemath-combinatorics-test.jar
javac --release 22 -Xlint:all -Werror -cp target/ricemath-combinatorics-test.jar -d target/java-jar-test \
  java/src/test/java/com/ricemath/combinatorics/Replay.java
env -u RICEMATH_COMBINATORICS_LIB java --enable-native-access=ALL-UNNAMED \
  -cp target/ricemath-combinatorics-test.jar:target/java-jar-test com.ricemath.combinatorics.Replay
if grep -E '^\s*-?\s*uses:' .github/workflows/maven.yml | grep -Ev '@[0-9a-f]{40}( |$)'; then echo "ERROR: maven.yml has an action without a full commit id"; exit 1; fi
if grep -E 'uses:\s*ricemath/' .github/workflows/maven.yml; then echo "ERROR: maven.yml uses a workflow of another repository"; exit 1; fi
grep -q "startsWith(github.ref, 'refs/tags/v')" .github/workflows/maven.yml
grep -q 'environment: maven-central' .github/workflows/maven.yml
step "C# binding (net10.0): build with no package source, format check, fixture replay"
bash csharp/tools/test.sh
step "C# package: pack for this platform, check the metadata, replay from the package"
bash csharp/tools/pack.sh
bash csharp/pack.sh
if grep -E '^\s*-?\s*uses:' .github/workflows/nuget.yml | grep -Ev '@[0-9a-f]{40}( |$)'; then echo "ERROR: nuget.yml has an action without a full commit id"; exit 1; fi
if grep -E 'uses:\s*ricemath/' .github/workflows/nuget.yml; then echo "ERROR: nuget.yml uses a workflow of another repository"; exit 1; fi
if grep -Ei 'publish --|nuget push|NUGET_API_KEY|secrets\.' .github/workflows/nuget.yml; then echo "ERROR: nuget.yml publishes or uses a key"; exit 1; fi
grep -q 'name: nuget-package' .github/workflows/nuget.yml
step "JavaScript lint v1"
JS_FILES=$(find wasm js tools \( -name '*.js' -o -name '*.mjs' \) 2>/dev/null | sort || true)
if [ -z "$JS_FILES" ]; then echo "SKIPPED: no JavaScript files"; fi
for f in $JS_FILES; do if have node; then node --check "$f"; fi; done
if [ -n "$(find wasm/js -name '*.js' 2>/dev/null || true)" ] && have tsc; then tsc -p tools/lint/tsconfig.lint.json; fi
step "WebAssembly package: build the module, check the types, replay the fixtures under Node"
if rustup target list --installed 2>/dev/null | grep -qx wasm32-unknown-unknown; then
  cargo build --offline --locked $J --release --target wasm32-unknown-unknown -p ricemath-combinatorics-wasm
  cp target/wasm32-unknown-unknown/release/ricemath_combinatorics_wasm.wasm wasm/js/combinatorics.wasm
  cp NOTICE wasm/js/NOTICE
  if have tsc; then tsc -p tools/lint/tsconfig.lint.json; fi
  if have node; then node wasm/tests/replay.mjs; fi
  if have node; then node wasm/tests/examples.mjs; fi
else
  echo "SKIPPED: rust target wasm32-unknown-unknown is not installed on this host"
fi
step "Python lint v1"
if have ruff; then ruff check --config tools/lint/ruff-baseline.toml $(find tools tests -name '*.py' | sort); fi
step "Python package: bundle the C library and test the wheel offline"
cp LICENSE-MIT LICENSE-APACHE NOTICE python/
python3 -I tests/notice/check_notice_copies.py
PYTHON_WHEEL=$(python3 -I python/build_backend.py target/python-dist)
python3 -I python/tests/run.py "target/python-dist/$PYTHON_WHEEL"
if have ruff; then ruff check --config tools/lint/ruff.toml python; fi
have mypy || { echo "gate: mypy is missing; the Python type check cannot be skipped" >&2; exit 1; }
mypy --strict python/pyrmathcombinatorics
step "R package: build against the C library and replay the fixtures with testthat"
if have Rscript && have R && Rscript -e 'quit(status = !requireNamespace("testthat", quietly = TRUE))' >/dev/null 2>&1; then
  mkdir -p target/rlib
  R CMD INSTALL --no-docs --library=target/rlib r
  R_LIBS="$PWD/target/rlib${R_LIBS:+:$R_LIBS}" Rscript -e 'library(testthat); library(ricemathcombinatorics); test_dir("r/tests/testthat", reporter = "summary", stop_on_failure = TRUE)'
else
  echo "SKIPPED: Rscript, R or testthat is not installed"
fi
step "shell lint v1"
for f in $(find tools -name '*.sh' | sort); do bash -n "$f"; done

step "cargo test"
cargo test --offline --locked $J --workspace

step "package files: the crate package lists only function tests and their data"
cargo package --no-verify --allow-dirty --offline --list >target/package-files.txt

step "package test: unpack the crate package and test it with no python3, node or git"
PKG_ROOT=$(pwd)
PKG_TMP=$(mktemp -d)
trap 'rm -rf "$PKG_TMP"' EXIT
cargo package --no-verify --allow-dirty --offline
shopt -s nullglob
pkg_crates=("$PKG_ROOT"/target/package/ricemath-combinatorics-*.crate)
if [ "${#pkg_crates[@]}" -ne 1 ]; then echo "GATE FAILED: expected exactly one .crate file" >&2; exit 1; fi
mkdir -p "$PKG_TMP/unpacked" "$PKG_TMP/bin"
tar -xzf "${pkg_crates[0]}" -C "$PKG_TMP/unpacked"
for tool in cargo rustc cc gcc ld as ar; do
  tool_path=$(command -v "$tool" || true)
  if [ -n "$tool_path" ]; then ln -s "$tool_path" "$PKG_TMP/bin/$tool"; fi
done
for tool in python3 node git; do
  printf '#!/bin/sh\necho "%s is not available in the package test" >&2\nexit 127\n' "$tool" >"$PKG_TMP/bin/$tool"
  chmod +x "$PKG_TMP/bin/$tool"
done
pkg_dirs=("$PKG_TMP"/unpacked/ricemath-combinatorics-*)
mkdir -p "$PKG_ROOT/target/package-test"
if ! (cd "${pkg_dirs[0]}" && env PATH="$PKG_TMP/bin" HOME="$HOME" CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}" CARGO_TARGET_DIR="$PKG_ROOT/target/package-test" cargo test --offline >"$PKG_TMP/out.txt" 2>&1); then
  cat "$PKG_TMP/out.txt"
  echo "GATE FAILED: package test failed" >&2
  exit 1
fi
pkg_total=$(python3 -I -c 'import re,sys; print(sum(int(n) for n in re.findall(r"test result: ok\. (\d+) passed", open(sys.argv[1]).read())))' "$PKG_TMP/out.txt")
echo "package tests passed: $pkg_total"
if [ "$pkg_total" -eq 0 ]; then echo "GATE FAILED: the package test ran 0 tests" >&2; exit 1; fi
rm -rf "$PKG_TMP"
trap - EXIT

step "validation report is made again and matches docs/validation-report.json"
cargo run --offline --locked $J --quiet --example validation_report -- target/validation-report.json
cmp docs/validation-report.json target/validation-report.json

step "cargo test --no-default-features (no_std mode on the host)"
cargo test --offline --locked $J --no-default-features

step "cargo doc, warnings are errors"
RUSTDOCFLAGS="-D warnings" cargo doc --offline --locked $J --workspace --no-deps

step "no_std build for a microcontroller target (thumbv7em-none-eabihf)"
if rustup target list --installed 2>/dev/null | grep -qx thumbv7em-none-eabihf; then
  cargo build --offline --locked $J --no-default-features --target thumbv7em-none-eabihf
else
  echo "SKIPPED: rust target thumbv7em-none-eabihf is not installed on this host"
fi

JS_TOOLS="${RICEMATH_JS_TOOLS:-$HOME/.local/share/ricemath-js-tools}"; PATH="$JS_TOOLS/node_modules/.bin:$PATH"
step "Excel: functions.json matches the JSDoc"
if [ -f excel/tools/addin.mjs ] && have node; then node excel/tools/addin.mjs functions-json --check; else echo "SKIPPED: excel/tools/addin.mjs does not exist yet"; fi
step "Excel: tsc --strict --noEmit"
if have tsc; then
  tsc -p excel/tsconfig.json --noEmit
  if [ -d "$JS_TOOLS/node_modules/@types/node" ]; then
    tsc --noEmit --strict --erasableSyntaxOnly --allowImportingTsExtensions --verbatimModuleSyntax --noUncheckedIndexedAccess --skipLibCheck --target ES2022 --module ESNext --moduleResolution Bundler --types node --typeRoots "$JS_TOOLS/node_modules/@types" excel/src/*.ts excel/tests/*.ts
  fi
fi
step "Excel: eslint (typescript-eslint strict) and prettier --check"
if grep -rnE 'eslint-disable' excel/src excel/tests 2>/dev/null | grep -vE 'eslint-disable-next-line [@a-z/-]+ -- .+'; then
  echo "ERROR: an eslint-disable needs a rule and ' -- <reason>'"; exit 1
fi
if have eslint && [ -d "$JS_TOOLS/node_modules/typescript-eslint" ]; then
  ESLINT_TARGETS="excel/src"
  if [ -d "$JS_TOOLS/node_modules/@types/node" ]; then ESLINT_TARGETS="excel/src excel/tests"
  else echo "SKIPPED: @types/node is not installed under $JS_TOOLS, so excel/tests is not linted"; fi
  eslint --config excel/eslint.config.mjs --max-warnings 0 $ESLINT_TARGETS
else
  echo "SKIPPED: typescript-eslint is not installed under $JS_TOOLS"
fi
if have prettier; then prettier --config excel/package.json --check excel; fi
step "Excel: manifest check"
if [ -f excel/manifest.xml ] && have node; then node excel/tools/addin.mjs check-manifest; else echo "SKIPPED: excel/manifest.xml does not exist yet"; fi
step "Excel: custom functions under Node over the wasm module"
if [ -f wasm/js/combinatorics.wasm ] && have node; then
  RICEMATH_COMBINATORICS_WASM="$PWD/wasm/js/combinatorics.wasm" node --experimental-strip-types --test excel/tests/*.test.ts
else
  echo "SKIPPED: node or the wasm module is missing"
fi
step "Excel: add-in build"
if [ -f excel/tools/addin.mjs ] && have tsc; then node excel/tools/addin.mjs build target/excel/dist; else echo "SKIPPED: excel/tools/addin.mjs does not exist yet"; fi

export PATH="$PATH:$HOME/.local/go/bin:$HOME/.local/bin:$HOME/go/bin"
export GOTOOLCHAIN=local GOPROXY=off GOWORK=off GOFLAGS=
have_go() {
  if ! command -v go >/dev/null 2>&1; then
    echo "SKIPPED: go is not installed; $1"
    return 1
  fi
}

step "Go: build, vet, standard library only (go/)"
if have_go "no Go build or vet"; then
  test ! -e go/go.sum
  ! grep -q '^require' go/go.mod
  (cd go && go build ./... && go vet ./...)
fi

step "Go: gofumpt -l and goimports -l print nothing"
if have_go "no Go format check"; then
  for tool in gofumpt goimports; do
    if command -v "$tool" >/dev/null 2>&1; then
      out=$("$tool" -l go)
      if [ -n "$out" ]; then
        echo "$tool: files need formatting:"
        echo "$out"
        exit 1
      fi
    else
      echo "SKIPPED: $tool is not installed"
    fi
  done
fi

step "Go: staticcheck and golangci-lint"
if have_go "no Go lint"; then
  if command -v staticcheck >/dev/null 2>&1; then
    (cd go && staticcheck ./...)
  else
    echo "SKIPPED: staticcheck is not installed"
  fi
  if command -v golangci-lint >/dev/null 2>&1; then
    (cd go && golangci-lint run ./...)
  else
    echo "SKIPPED: golangci-lint is not installed"
  fi
fi

step "Go: tests with the race detector, benchmarks once"
if have_go "no Go tests"; then
  if command -v cc >/dev/null 2>&1; then
    (cd go && CGO_ENABLED=1 go test -race -count=1 ./... && CGO_ENABLED=1 go test -run '^$' -bench . -benchtime 1x ./...)
  else
    echo "SKIPPED: cc is not installed; Go race detector and cgo package"
    (cd go && CGO_ENABLED=0 go test -count=1 ./... && CGO_ENABLED=0 go test -run '^$' -bench . -benchtime 1x ./...)
  fi
fi

step "Go: cross builds linux/arm64 darwin/arm64 windows/amd64 js/wasm, big-endian linux/s390x"
if have_go "no Go cross builds"; then
  for pair in linux/arm64 darwin/arm64 windows/amd64 js/wasm linux/s390x; do
    (cd go && CGO_ENABLED=0 GOOS="${pair%/*}" GOARCH="${pair#*/}" go build ./...)
  done
  (cd go && CGO_ENABLED=0 GOOS=linux GOARCH=s390x go vet ./...)
fi

step "Ada: required tools (a missing tool fails the gate with its name)"
for tool in gnat gprbuild gnatformat gnatcheck gnatprove; do
  require_tool "$tool"
done
if [ ! -f /usr/share/gpr/aunit.gpr ] && [ ! -f "$HOME/.local/share/gpr/aunit.gpr" ] && [ -z "${GPR_PROJECT_PATH:-}" ]; then
  echo "GATE FAILED: required tool AUnit (aunit.gpr) is missing" >&2
  exit 1
fi
ADA_OUT="$PWD/target/ada"

step "Ada: build, warnings are errors"
gprbuild -q -P ada/ricemath_combinatorics.gpr -XADA_BUILD_DIR="$ADA_OUT"

step "Ada: gnatformat --check"
gnatformat --check -P ada/ricemath_combinatorics.gpr -XADA_BUILD_DIR="$ADA_OUT"

step "Ada: gnatcheck"
GNATCHECK_OUT="$ADA_OUT/check/gnatcheck.out"
rm -f "$GNATCHECK_OUT"
if ! gnatcheck_text=$(cd ada && gnatcheck -P ricemath_combinatorics.gpr -XADA_BUILD_DIR="$ADA_OUT" --subdirs=check -rules -from=gnatcheck.rules 2>&1); then
  echo "GATE FAILED: gnatcheck found rule violations. Findings (file:line:column: rule text):" >&2
  findings=""
  if [ -f "$GNATCHECK_OUT" ]; then
    findings=$(grep -E '^[^[:space:]].*:[0-9]+:[0-9]+' "$GNATCHECK_OUT" || true)
  fi
  if [ -n "$findings" ]; then
    printf '%s\n' "$findings" >&2
  else
    echo "No finding line was found in $GNATCHECK_OUT. The output of gnatcheck follows:" >&2
    printf '%s\n' "$gnatcheck_text" >&2
    echo "The step looked for: $GNATCHECK_OUT" >&2
  fi
  exit 1
fi

step "Ada: gnatprove level 2, silver"
gnatprove -P ada/ricemath_combinatorics.gpr -XADA_BUILD_DIR="$ADA_OUT" --level=2 --mode=silver -j2 --warnings=error

step "Ada: AUnit tests (Float and Long_Float)"
gprbuild -q -P ada/tests/ricemath_tests.gpr -XADA_BUILD_DIR="$ADA_OUT"
"$ADA_OUT/test_main" "$PWD/Cargo.toml"

PATH="$PATH:$HOME/perl5/bin"; export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
PERL_FILES=$(find perl -type f \( -name '*.pm' -o -name '*.t' -o -name '*.pl' -o -name Makefile.PL \) | sort)
PERL_PM=$(find perl -type f -name '*.pm' | sort)

step "Perl: perl -c and podchecker (perl/)"
if have perl; then
  for f in $PERL_FILES; do perl -Iperl/lib -c "$f"; done
  if have podchecker; then
    for f in $PERL_PM; do
      pod_out=$(podchecker -warnings -warnings "$f" 2>&1) || { echo "$pod_out"; exit 1; }
      if printf '%s\n' "$pod_out" | grep -q '^\*\*\* \(ERROR\|WARNING\)'; then
        echo "$pod_out"; exit 1
      fi
    done
  fi
fi

step "Perl: perlcritic severity 3 with perl/.perlcriticrc"
if [ -n "$(grep -rnE '## no critic' perl --include='*.pm' --include='*.t' --include='*.pl' --include=Makefile.PL | grep -vE '## no critic \([A-Za-z:]+\) -- .+' || true)" ]; then
  echo "A '## no critic' line needs a policy name and a reason:"
  grep -rnE '## no critic' perl --include='*.pm' --include='*.t' --include='*.pl' --include=Makefile.PL | grep -vE '## no critic \([A-Za-z:]+\) -- .+' || true
  exit 1
fi
if have perlcritic; then
  # shellcheck disable=SC2086
  perlcritic --profile perl/.perlcriticrc $PERL_FILES
fi

step "Perl: perltidy -st shows no change"
if have perltidy; then
  for f in $PERL_FILES; do perltidy --profile=perl/.perltidyrc -st "$f" | diff -u "$f" -; done
fi

step "Perl: tests under prove"
if ! perl -MFFI::Platypus=2.00 -e1 >/dev/null 2>&1; then
  echo "SKIPPED: FFI::Platypus 2.00 is not installed"
elif ! perl -MTest2::V0 -e1 >/dev/null 2>&1; then
  echo "SKIPPED: Test2::V0 is not installed"
else
  cargo build --offline --locked $J --release -p ricemath-combinatorics-capi
  mkdir -p target/perl
  if [ -f wasm/examples/fixture_results.rs ]; then
    cargo run --offline --locked $J --quiet -p ricemath-combinatorics-wasm --example fixture_results > target/perl/fixture_results.tsv
  else
    echo "NOTE: wasm/examples/fixture_results.rs does not exist yet; the results file is empty"
    : > target/perl/fixture_results.tsv
  fi
  RICEMATH_COMBINATORICS_LIB="$PWD/target/release/libricemath_combinatorics_capi.so" RICEMATH_COMBINATORICS_RESULTS="$PWD/target/perl/fixture_results.tsv" prove -I perl/lib -r perl/t
fi

XLL_CC=x86_64-w64-mingw32-gcc
XLL_TARGET=x86_64-pc-windows-gnu
# Gate tools are required: a missing tool or Rust target fails the step and names what is missing.
xll_need() {
  command -v "$1" >/dev/null 2>&1 || { echo "ERROR: $1 is not installed; the XLL steps need it"; exit 1; }
}
xll_need_target() {
  if ! rustup target list --installed 2>/dev/null | grep -qx "$XLL_TARGET"; then
    echo "ERROR: the Rust target $XLL_TARGET is not installed; the XLL steps need it"; exit 1
  fi
}
XLL_FLAGS="-std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -Icapi/include -Iexcel-xll/src"
XLL_LIB="target/$XLL_TARGET/release/libricemath_combinatorics_capi.a"

step "XLL: capi static library (windows-gnu)"
xll_need_target
cargo build --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-combinatorics-capi

step "XLL: cross build with -Werror"
xll_need "$XLL_CC"
mkdir -p target/xll
XLL_NATIVE=$(cargo rustc --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-combinatorics-capi --lib --crate-type staticlib -- --print native-static-libs 2>&1 | sed -n 's/.*native-static-libs: //p' | tail -n 1 || true)
if [ -z "$XLL_NATIVE" ]; then XLL_NATIVE="-lkernel32 -ladvapi32 -lntdll -luserenv -lws2_32 -lbcrypt"; fi
# shellcheck disable=SC2086
"$XLL_CC" $XLL_FLAGS -shared -static-libgcc excel-xll/src/xll.c "$XLL_LIB" $XLL_NATIVE -o target/xll/ricemath_combinatorics.xll
# shellcheck disable=SC2086
"$XLL_CC" $XLL_FLAGS -static-libgcc excel-xll/tests/harness.c "$XLL_LIB" $XLL_NATIVE -o target/xll/harness.exe

step "XLL: clang-tidy and cppcheck"
xll_need clang-tidy
xll_need cppcheck
XLL_MINGW_INC=/usr/x86_64-w64-mingw32/include
clang-tidy --config-file=excel-xll/.clang-tidy --quiet excel-xll/src/xll.c excel-xll/tests/harness.c -- -std=c11 --target=x86_64-w64-mingw32 -isystem "$XLL_MINGW_INC" -Icapi/include -Iexcel-xll/src
cppcheck --platform=win64 --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c11 --quiet -D_WIN64 -Icapi/include -Iexcel-xll/src excel-xll/src/xll.c excel-xll/tests/harness.c

step "XLL: UDF harness under wine"
xll_need wine
mkdir -p target/xll/run target/xll/tmp
chmod 700 target/xll/run
if [ -f wasm/examples/fixture_results.rs ]; then
  cargo run --offline --locked $J --quiet -p ricemath-combinatorics-wasm --example fixture_results > target/xll/fixture_results.tsv
else
  echo "NOTE: wasm/examples/fixture_results.rs does not exist yet; the results file is empty"
  : > target/xll/fixture_results.tsv
fi
XDG_RUNTIME_DIR="$PWD/target/xll/run" TMPDIR="$PWD/target/xll/tmp" WINEPREFIX="$PWD/target/xll/wine" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" wine target/xll/harness.exe target/xll/ricemath_combinatorics.xll target/xll/fixture_results.tsv tests/fixtures

step "MATLAB: generated files match the C header"
python3 -I tools/matlab/gen_mex.py --check
step "MATLAB: miss_hit mh_style, mh_lint, mh_metric --ci (matlab/)"
MATLAB_T0=$SECONDS
if grep -rnE 'mh:ignore_style *$|mh:ignore_style *--? *$|pragma Justify *\([^,)]*\) *;|pragma Justify *\([^,)]*, *"[^"]*" *\) *;' matlab --include='*.m' | grep -v 'matlab/generated/' ; then
  echo "ERROR: a MATLAB lint exception has no reason"; exit 1
fi
for mh in mh_style mh_lint mh_metric; do
  if have "$mh"; then (cd matlab && "$mh" $([ "$mh" = mh_metric ] && echo --ci || echo --brief) .); else echo "SKIPPED: $mh is not installed"; fi
done
step "MATLAB: MEX gateway C lint"
if ! have mkoctfile; then echo "SKIPPED: mkoctfile is not installed"
else
  M_INC="-Icapi/include -Imatlab/src -Imatlab/generated"
  M_SYS="-isystem $(mkoctfile -p OCTINCLUDEDIR)"
  gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer $M_INC $M_SYS -c matlab/src/mex_core.c -o /dev/null
  if have clang-tidy; then clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet matlab/src/mex_core.c -- -std=c99 $M_INC $M_SYS; else echo "SKIPPED: clang-tidy is not installed"; fi
  if have cppcheck; then cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet $M_INC matlab/src/mex_core.c; else echo "SKIPPED: cppcheck is not installed"; fi
fi
step "MATLAB: mkoctfile --mex build and Octave tests"
if ! have octave || ! have mkoctfile; then echo "SKIPPED: octave or mkoctfile is not installed"
else
  cargo build --offline --locked $J --release -p ricemath-combinatorics-capi
  mkdir -p target/matlab
  CFLAGS="-std=c99 -O2 -Wall -Wextra -Werror" mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_combinatorics_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_combinatorics_mex.mex
  if [ -f wasm/examples/fixture_results.rs ]; then
    cargo run --offline --locked $J --quiet -p ricemath-combinatorics-wasm --example fixture_results > target/matlab/fixture_results.tsv
  else
    echo "NOTE: wasm/examples/fixture_results.rs does not exist yet; the results file is empty"
    : > target/matlab/fixture_results.tsv
  fi
  RICEMATH_COMBINATORICS_RESULTS="$PWD/target/matlab/fixture_results.tsv" octave --no-gui --no-window-system --norc --quiet --eval "addpath('matlab/src', 'matlab/generated', 'target/matlab', 'matlab/tests'); exit(run_tests())"
fi
echo "MATLAB steps took $((SECONDS - MATLAB_T0)) seconds"

# A step of a task is a file of its own: tools/gate.d/NN-WRITER.sh, in the order of the numbers. It runs in a shell of its own.
for part in tools/gate.d/[0-9][0-9]-*.sh; do
    [ -f "$part" ] || continue
    (. "./$part")
done

step "User pages: self test"
python3 -I tools/check_pages.py --self-test

step "User pages: form of each page"
python3 -I tools/check_pages.py

step "Kotlin package tests"
if [ -f kotlin/gate.sh ]; then bash kotlin/gate.sh; else echo "Kotlin: no kotlin/gate.sh, the package is in preparation"; fi

step "PHP package tests"
if [ -f php/gate.sh ]; then bash php/gate.sh; else echo "PHP: no php/gate.sh, the package is in preparation"; fi

step "Swift package tests"
if [ -f swift/gate.sh ]; then bash swift/gate.sh; else echo "Swift: no swift/gate.sh, the package is in preparation"; fi

step "Visual Basic package tests"
if [ -f vb/gate.sh ]; then bash vb/gate.sh; else echo "Visual Basic: no vb/gate.sh, the package is in preparation"; fi

printf '\nGATE GREEN\n'
