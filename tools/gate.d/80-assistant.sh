# Read the assistant catalogue with the same bundled library as the Python wheel tests.
step "Assistant catalogue: missing entries, examples and search"
python3 -I - "target/python-dist/$PYTHON_WHEEL" <<'PY'
import runpy
import sys
import tempfile
import zipfile

with tempfile.TemporaryDirectory() as directory:
    with zipfile.ZipFile(sys.argv[1]) as archive:
        archive.extractall(directory)
    sys.path.insert(0, directory)
    for mode in ("--self-test", ""):
        sys.argv = ["tools/check_assistant.py", "pyrmathcombinatorics", mode]
        runpy.run_path("tools/check_assistant.py", run_name="__main__")
PY
