# Native compilation and independent replay. A missing compiler is an error.
step "Blood native package, live tests and Rust reference replay"
if ! have blood; then
    printf 'MISSING TOOL: blood\n' >&2
    exit 1
fi
python3 -I tools/blood/check_native.py
node tools/blood/test_native.mjs
python3 -I tools/blood/check_page.py
node tools/blood/test_page.mjs
python3 -I - <<'PY'
from pathlib import Path
import shutil
root = Path('target/blood')
if root.exists():
    shutil.rmtree(root)
root.mkdir(parents=True)
shutil.copytree('blood', root / 'work', ignore=shutil.ignore_patterns('.blood'))
PY
cargo run --offline --locked --quiet --example blood_table > target/blood/table.tsv
BLOOD_VERSION=$(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood --version)
case "$BLOOD_VERSION" in
    'blood 0.0.25 '*) ;;
    *) printf 'Blood: required blood 0.0.25, found %s\n' "$BLOOD_VERSION" >&2; exit 1 ;;
esac
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check bench)
node blood/bench/test_bench.mjs
# Inspect this invocation's stdout directly; never read a compiler log or a prior result.
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood test) | python3 -I tools/blood/check_native.py --live
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood lint)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build check.main -o ../replay)
node tools/blood/test_replay.mjs
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build example.main -o ../example)
target/blood/example > target/blood/example.txt
python3 -I tools/blood/check_page.py --output target/blood/example.txt
