"""Check that each package and archive that ships NOTICE has the same NOTICE as the root.

Run: python3 -I tests/notice/check_notice_copies.py. The gate runs it. The C archive and the
platform wheels are built by workflows, so this check reads their copy steps; the wheel itself is
checked by python/tests/run.py.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent


def read(relative: str) -> str:
    """Return the text of a file of the repository."""
    return (ROOT / relative).read_text(encoding="utf-8")


def check() -> list[str]:
    """Return the failed checks; an empty list means all pass."""
    failures = []
    root = (ROOT / "NOTICE").read_bytes()
    for copy in ("wasm/js/NOTICE", "python/NOTICE"):
        path = ROOT / copy
        if not path.is_file() or path.read_bytes() != root:
            failures.append(f"{copy} is missing or differs from NOTICE; run the gate to copy it")
    if '"NOTICE"' not in read("wasm/js/package.json"):
        failures.append("wasm/js/package.json files does not list NOTICE")
    if "cp NOTICE wasm/js/NOTICE" not in read("wasm/build-npm.sh"):
        failures.append("wasm/build-npm.sh does not copy NOTICE into wasm/js")
    if "NOTICE" not in read(".github/workflows/c-release.yml").split("Stage the archive files")[1][:600]:
        failures.append("c-release.yml does not copy NOTICE into the C archive")
    for line in read(".github/workflows/platform-wheels.yml").splitlines():
        if "cp LICENSE-MIT LICENSE-APACHE python/" in line and "NOTICE" not in line:
            failures.append(f"platform-wheels.yml copies licence files without NOTICE: {line.strip()}")
    if "License-File: NOTICE" not in read("python/build_backend.py"):
        failures.append("python/build_backend.py does not name NOTICE as a licence file")
    if '"NOTICE"' not in read("python/build_backend.py"):
        failures.append("python/build_backend.py does not pack NOTICE in the wheel")
    gate = read("tools/gate.sh")
    if "third_party_notices.py --check" not in gate:
        failures.append("tools/gate.sh has no NOTICE --check step")
    if "cp LICENSE-MIT LICENSE-APACHE NOTICE python/" not in gate:
        failures.append("tools/gate.sh does not copy NOTICE into python/ before the wheel build")
    return failures


def main() -> int:
    """Print each failure and return 1 when any check fails."""
    failures = check()
    for failure in failures:
        print(f"NOTICE copy check: {failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
