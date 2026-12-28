#!/usr/bin/env bash
# Build and test the Visual Basic example and tests over the C# assembly. Works in a new clone.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
command -v dotnet >/dev/null 2>&1 || { echo "SKIPPED: Visual Basic: dotnet is not installed, nothing was tested"; exit 0; }
command -v python3 >/dev/null 2>&1 || { echo "ERROR: python3 is not installed; Visual Basic checks are required"; exit 1; }

cargo build --release --offline --locked -p ricemath-combinatorics-capi
LIB=$(python3 -I -c 'import pathlib, sys; name = "ricemath_combinatorics_capi.dll" if sys.platform == "win32" else "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else "libricemath_combinatorics_capi.so"; print(pathlib.Path("target/release", name).resolve())')
[ -f "$LIB" ] || { echo "ERROR: $LIB was not built"; exit 1; }

# The replay data tests/fixtures/values.tsv is in the repository; the C# step writes no data.
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
OUT=target/vb
rm -rf "$OUT/nosrc" "$OUT/example-out"
mkdir -p "$OUT/nosrc" "$OUT/example-out"
NOSRC=$(cd "$OUT/nosrc" && pwd)
TESTS=vb/tests/RiceMath.Combinatorics.Vb.Tests.vbproj
EXAMPLE=vb/example/Example.vbproj
for project in "$TESTS" "$EXAMPLE"; do
  dotnet restore "$project" "-p:RestoreSources=$NOSRC" --verbosity quiet
  dotnet build "$project" -c Release --no-restore -warnaserror --verbosity quiet
done
RICEMATH_COMBINATORICS_LIB="$LIB" dotnet run --project "$TESTS" -c Release --no-build --no-restore

# The example and its output come from the page.
python3 -I - vb/README.md vb/example/Program.vb "$OUT/example-out" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
code = re.search(r"## Complete example.*?```vb\n(.*?)```", text, re.S)
want = re.search(r"## Complete example.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not code or not want:
    sys.exit("ERROR: the page has no complete example with its output")
if pathlib.Path(sys.argv[2]).read_text(encoding="utf-8") != code.group(1):
    sys.exit("ERROR: vb/example/Program.vb differs from the example of the page")
(pathlib.Path(sys.argv[3]) / "expected.txt").write_text(want.group(1), encoding="utf-8")
PY
RICEMATH_COMBINATORICS_LIB="$LIB" dotnet run --project "$EXAMPLE" -c Release --no-build --no-restore > "$OUT/example-out/actual.txt"
diff "$OUT/example-out/expected.txt" "$OUT/example-out/actual.txt" || { echo "ERROR: the example output differs from the page"; exit 1; }
echo "Visual Basic: all tests and the example passed"
