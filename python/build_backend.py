"""Build a platform wheel offline with the standard library and Cargo.

Run from the repository: python3 python/build_backend.py target/python-dist
The PEP 517 frontend can also call build_wheel with no build dependencies.
"""

import base64
import csv
import hashlib
import io
import re
import shutil
import subprocess
import sys
import sysconfig
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def build_wheel(
    wheel_directory: str,
    config_settings: dict[str, object] | None = None,
    metadata_directory: str | None = None,
) -> str:
    """Build the C library and put it in a Python 3 platform wheel."""
    del config_settings, metadata_directory
    cargo = shutil.which("cargo")
    if cargo is None:
        msg = "Cargo is required to build the C library"
        raise RuntimeError(msg)
    subprocess.run(
        [
            "cargo",
            "build",
            "--offline",
            "--locked",
            "-j",
            "2",
            "--release",
            "--target-dir",
            "target",
            "-p",
            "ricemath-combinatorics-capi",
        ],
        executable=cargo,
        cwd=ROOT,
        check=True,
    )
    version = re.search(r'^version = "([^"]+)"', (ROOT / "Cargo.toml").read_text(), re.MULTILINE)
    if version is None:
        msg = "Cargo.toml has no version"
        raise ValueError(msg)
    number = version.group(1)
    if f'version = "{number}"' not in (HERE / "pyproject.toml").read_text():
        msg = "Python and Cargo versions differ"
        raise ValueError(msg)
    platform = sysconfig.get_platform().replace("-", "_").replace(".", "_")
    tag = f"py3-none-{platform}"
    filename = f"pyrmathcombinatorics-{number}-{tag}.whl"
    dist = f"pyrmathcombinatorics-{number}.dist-info"
    suffix = ".dll" if sys.platform == "win32" else ".dylib" if sys.platform == "darwin" else ".so"
    prefix = "" if sys.platform == "win32" else "lib"
    library = f"{prefix}ricemath_combinatorics_capi{suffix}"
    files = {
        f"pyrmathcombinatorics/{name}": (HERE / "pyrmathcombinatorics" / name).read_bytes()
        for name in ("__init__.py", "py.typed")
    }
    files[f"pyrmathcombinatorics/{library}"] = (ROOT / "target/release" / library).read_bytes()
    metadata = (
        f"Metadata-Version: 2.4\nName: pyrmathcombinatorics\nVersion: {number}\n"
        "Summary: Exact combinatorial functions over the ricemath C library.\n"
        "Requires-Python: >=3.10\nLicense-Expression: MIT OR Apache-2.0\n"
        "License-File: LICENSE-MIT\nLicense-File: LICENSE-APACHE\n"
        "Description-Content-Type: text/markdown\n\n"
    )
    files[f"{dist}/METADATA"] = (metadata + (HERE / "README.md").read_text()).encode()
    files[f"{dist}/WHEEL"] = (
        f"Wheel-Version: 1.0\nGenerator: pyrmathcombinatorics\nRoot-Is-Purelib: false\nTag: {tag}\n"
    ).encode()
    for license_file in ("LICENSE-MIT", "LICENSE-APACHE"):
        files[f"{dist}/licenses/{license_file}"] = (HERE / license_file).read_bytes()
    record = io.StringIO(newline="")
    writer = csv.writer(record, lineterminator="\n")
    for name, data in files.items():
        digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
        writer.writerow((name, f"sha256={digest}", len(data)))
    writer.writerow((f"{dist}/RECORD", "", ""))
    files[f"{dist}/RECORD"] = record.getvalue().encode()
    destination = Path(wheel_directory)
    destination.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(destination / filename, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, data in files.items():
            archive.writestr(name, data)
    return filename


if __name__ == "__main__":
    print(build_wheel(sys.argv[1]))
