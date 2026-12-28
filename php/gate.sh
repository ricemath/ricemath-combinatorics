#!/usr/bin/env bash
# Gate of the PHP package: generator check, build, syntax, tests and the example of the page.
set -euo pipefail
command -v php >/dev/null 2>&1 || { echo "SKIPPED: PHP: php is not installed, nothing was tested"; exit 0; }
cd "$(dirname "${BASH_SOURCE[0]}")/.."

php -r 'exit(PHP_VERSION_ID >= 80200 ? 0 : 1);' || { echo "ERROR: PHP is older than 8.2"; exit 1; }
php -r 'exit(extension_loaded("ffi") ? 0 : 1);' || { echo "ERROR: the PHP extension ffi is not loaded"; exit 1; }

python3 -I tools/gen_php.py --check
cargo build --release --offline --locked -p ricemath-combinatorics-capi
case "$(uname -s)" in
  Darwin) LIB_NAME=libricemath_combinatorics_capi.dylib ;;
  MINGW* | MSYS* | CYGWIN*) LIB_NAME=ricemath_combinatorics_capi.dll ;;
  *) LIB_NAME=libricemath_combinatorics_capi.so ;;
esac
RICEMATH_COMBINATORICS_LIB="$PWD/target/release/$LIB_NAME"
export RICEMATH_COMBINATORICS_LIB
[ -f "$RICEMATH_COMBINATORICS_LIB" ] || { echo "ERROR: $RICEMATH_COMBINATORICS_LIB was not built"; exit 1; }

# The replay data is the committed file that the Java replay reads; no earlier step writes it.
[ -f tests/fixtures/values.tsv ] || { echo "ERROR: tests/fixtures/values.tsv is missing"; exit 1; }
mkdir -p target/php

while IFS= read -r file; do php -l "$file" >/dev/null; done < <(find php -name '*.php' | sort)
for test in coverage replay errors loader page; do
  echo "php test: $test"
  php -d ffi.enable=1 -d error_reporting=-1 "php/tests/$test.php"
done
echo "PHP: ok"
