#!/usr/bin/env bash
# Build and test the Swift package. Run from anywhere; it works in a new clone.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
command -v swift >/dev/null 2>&1 || { echo "SKIPPED: Swift: swift is not installed, nothing was tested"; exit 0; }
for tool in cargo python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is not installed; Swift checks are required"; exit 1; }
done

cargo build --release --offline --locked -p ricemath-combinatorics-capi
[ -f target/release/libricemath_combinatorics_capi.so ] || { echo "ERROR: target/release/libricemath_combinatorics_capi.so was not built"; exit 1; }

# The replay data tests/fixtures/values.tsv is in the repository; the Java step writes no data.
OUT="$PWD/target/swift"
LINK=(-Xlinker -L -Xlinker "$PWD/target/release" -Xlinker -rpath -Xlinker "$PWD/target/release")
mkdir -p "$OUT/example"
LOG="$OUT/test.log"
swift test --package-path swift --scratch-path "$OUT" -Xswiftc -warnings-as-errors "${LINK[@]}" 2>&1 | tee "$LOG"
# swift test ends with the exit code of the tests only when tee did not hide it.
grep -Eq "Executed [1-9][0-9]* tests?, with 0 failures" "$LOG" || { echo "ERROR: no executed test, or a failed test"; exit 1; }
grep -Eiq "skipped|with [1-9][0-9]* failures|warning:" "$LOG" && { echo "ERROR: a warning, a skipped test or a failed test"; exit 1; }

# The example and its output come from the page.
python3 -I - swift/README.md "$OUT/example" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
out = pathlib.Path(sys.argv[2])
code = re.search(r"## Complete example.*?```swift\n(.*?)```", text, re.S)
want = re.search(r"## Complete example.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not code or not want:
    sys.exit("ERROR: the page has no complete example with its output")
(out / "Example.swift").write_text(code.group(1), encoding="utf-8")
(out / "expected.txt").write_text(want.group(1), encoding="utf-8")
PY
diff "$OUT/example/Example.swift" swift/Sources/RiceMathCombinatoricsExample/main.swift \
  || { echo "ERROR: the example of the page differs from the example program"; exit 1; }
swift build --package-path swift --scratch-path "$OUT" -Xswiftc -warnings-as-errors "${LINK[@]}" --product RiceMathCombinatoricsExample
"$OUT/debug/RiceMathCombinatoricsExample" > "$OUT/example/actual.txt"
diff "$OUT/example/expected.txt" "$OUT/example/actual.txt" || { echo "ERROR: the example output differs from the page"; exit 1; }
echo "Swift: all tests and the example passed"
