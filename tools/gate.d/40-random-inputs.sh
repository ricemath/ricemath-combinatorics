# Each run draws a new table. A reported seed makes a failure repeatable.
need() { require_tools "$1" || exit 1; }
need python3
step "Random C inputs and number forms"
python3 -I tools/random_check.py --self-test
WORK=$(mktemp -d)
python3 -I tools/random_check.py --table "$WORK/random.tsv"
# The command must produce at least one data row, not only the seed.
python3 -I -c 'import pathlib, sys; lines = pathlib.Path(sys.argv[1]).read_text().splitlines(); assert len(lines) > 1 and any(line and not line.startswith("#") for line in lines), "random table has no case"' "$WORK/random.tsv"
