"""Check that each package and archive that ships NOTICE has the same NOTICE as the root.

Run: python3 -I tests/notice/check_notice_copies.py. The gate runs it. The C archive and the
platform wheels are built by workflows, so this check reads their copy steps; the wheel itself is
checked by python/tests/run.py.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
WHEEL_COPY = "cp LICENSE-MIT LICENSE-APACHE python/"


def read(relative: str) -> str:
    """Return the text of a file of the repository."""
    return (ROOT / relative).read_text(encoding="utf-8")


def copies_match() -> list[str]:
    """Return the failures of the NOTICE copies in wasm/js and python/."""
    root = (ROOT / "NOTICE").read_bytes()
    failures = []
    for copy in ("wasm/js/NOTICE", "python/NOTICE", "go/NOTICE"):
        path = ROOT / copy
        if not path.is_file() or path.read_bytes() != root:
            failures.append(f"{copy} is missing or differs from NOTICE; run the gate to copy it")
    return failures


def package_and_archive() -> list[str]:
    """Return the failures of the npm package and the C archive settings."""
    failures = []
    if '"NOTICE"' not in read("wasm/js/package.json"):
        failures.append("wasm/js/package.json files does not list NOTICE")
    if "cp NOTICE wasm/js/NOTICE" not in read("wasm/build-npm.sh"):
        failures.append("wasm/build-npm.sh does not copy NOTICE into wasm/js")
    stage = read(".github/workflows/c-release.yml").split("Stage the archive files")[1]
    if "NOTICE" not in stage[:600]:
        failures.append("c-release.yml does not copy NOTICE into the C archive")
    return failures


def wheel_settings() -> list[str]:
    """Return the failures of the wheel settings: workflows, backend and gate."""
    failures = [
        f"platform-wheels.yml copies licence files without NOTICE: {line}"
        for line in read(".github/workflows/platform-wheels.yml").splitlines()
        if WHEEL_COPY in line and "NOTICE" not in line
    ]
    backend = read("python/build_backend.py")
    if "License-File: NOTICE" not in backend or '"NOTICE"' not in backend:
        failures.append("python/build_backend.py does not name or pack NOTICE")
    gate = read("tools/gate.sh")
    if "third_party_notices.py --check" not in gate:
        failures.append("tools/gate.sh has no NOTICE --check step")
    if "cp LICENSE-MIT LICENSE-APACHE NOTICE python/" not in gate:
        failures.append("tools/gate.sh does not copy NOTICE into python/ before the wheel build")
    return failures


def check() -> list[str]:
    """Return the failed checks; an empty list means all pass."""
    return copies_match() + package_and_archive() + wheel_settings()


def main() -> int:
    """Print each failure and return 1 when any check fails."""
    failures = check()
    for failure in failures:
        print(f"NOTICE copy check: {failure}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
