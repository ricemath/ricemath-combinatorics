#!/usr/bin/env bash
# Build and test the Kotlin package. Run from anywhere; it works in a new clone.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
command -v kotlinc >/dev/null 2>&1 || { echo "SKIPPED: Kotlin: kotlinc is not installed, nothing was tested"; exit 0; }
for tool in javac java python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool is not installed; Kotlin checks are required"; exit 1; }
done
KOTLIN_HOME=$(dirname "$(dirname "$(readlink -f "$(command -v kotlinc)")")")
STDLIB="$KOTLIN_HOME/lib/kotlin-stdlib.jar"
[ -f "$STDLIB" ] || { echo "ERROR: kotlin-stdlib.jar is not in $KOTLIN_HOME/lib"; exit 1; }

cargo build --release --offline --locked -p ricemath-combinatorics-capi
LIB=$(python3 -I -c 'import pathlib, sys; name = "ricemath_combinatorics_capi.dll" if sys.platform == "win32" else "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else "libricemath_combinatorics_capi.so"; print(pathlib.Path("target/release", name).resolve())')
[ -f "$LIB" ] || { echo "ERROR: $LIB was not built"; exit 1; }

# The replay data tests/fixtures/values.tsv is in the repository; the Java step writes no data.
OUT=target/kotlin
rm -rf "$OUT"
mkdir -p "$OUT/java" "$OUT/main" "$OUT/test" "$OUT/example"
javac --release 22 -Xlint:all -Werror -d "$OUT/java" $(find java/src/main/java -name '*.java' | sort)
kotlinc -Werror -jvm-target 22 -cp "$OUT/java" -d "$OUT/main" \
  $(find kotlin/src/main/kotlin -name '*.kt' | sort)
kotlinc -Werror -jvm-target 22 -cp "$OUT/java:$OUT/main" -d "$OUT/test" \
  $(find kotlin/src/test/kotlin -name '*.kt' | sort)
CP="$OUT/test:$OUT/main:$OUT/java:$STDLIB"
for name in coverage replay errors page; do
  java --enable-native-access=ALL-UNNAMED -Dricemath.combinatorics.lib="$LIB" -cp "$CP" TestMainKt "$name"
done

# The example and its output come from the page.
python3 -I - kotlin/README.md "$OUT/example" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
out = pathlib.Path(sys.argv[2])
code = re.search(r"## Complete example.*?```kotlin\n(.*?)```", text, re.S)
want = re.search(r"## Complete example.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not code or not want:
    sys.exit("ERROR: the page has no complete example with its output")
(out / "Example.kt").write_text(code.group(1), encoding="utf-8")
(out / "expected.txt").write_text(want.group(1), encoding="utf-8")
PY
kotlinc -Werror -jvm-target 22 -cp "$OUT/java:$OUT/main" -d "$OUT/example" "$OUT/example/Example.kt"
java --enable-native-access=ALL-UNNAMED -Dricemath.combinatorics.lib="$LIB" \
  -cp "$OUT/example:$OUT/main:$OUT/java:$STDLIB" ExampleKt > "$OUT/example/actual.txt"
diff "$OUT/example/expected.txt" "$OUT/example/actual.txt" || { echo "ERROR: the example output differs from the page"; exit 1; }
echo "Kotlin: all tests and the example passed"
