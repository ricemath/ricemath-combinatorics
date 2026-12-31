"""Pack the local C library in a platform wheel with the standard library.

Run from the repository: python3 python/build_backend.py target/python-dist
The PEP 517 frontend can also call build_wheel with no build dependencies.
"""

import ast
import base64
import csv
import hashlib
import io
import re
import sys
import sysconfig
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent


def library_file(library: str) -> Path:
    """Return the C library to pack: the copy in _lib when present, else target/release."""
    packed = HERE / "pyrmathcombinatorics" / "_lib" / library
    if packed.is_file():
        return packed
    return ROOT / "target/release" / library


def build_wheel(
    wheel_directory: str,
    config_settings: dict[str, object] | None = None,
    metadata_directory: str | None = None,
) -> str:
    """Put the release C library in a Python 3 platform wheel."""
    del config_settings, metadata_directory
    cargo = (ROOT / "Cargo.toml").read_text(encoding="utf-8")
    version = re.search(r'^version = "([^"]+)"', cargo, re.MULTILINE)
    if version is None:
        msg = "Cargo.toml has no version"
        raise ValueError(msg)
    number = version.group(1)
    if f'version = "{number}"' not in (HERE / "pyproject.toml").read_text(encoding="utf-8"):
        msg = "Python and Cargo versions differ"
        raise ValueError(msg)
    platform = sysconfig.get_platform().replace("-", "_").replace(".", "_")
    tag = f"py3-none-{platform}"
    filename = f"pyrmathcombinatorics-{number}-{tag}.whl"
    dist = f"pyrmathcombinatorics-{number}.dist-info"
    suffix = ".dll" if sys.platform == "win32" else ".dylib" if sys.platform == "darwin" else ".so"
    prefix = "" if sys.platform == "win32" else "lib"
    library = f"{prefix}ricemath_combinatorics_capi{suffix}"
    config = (HERE / "pyproject.toml").read_text(encoding="utf-8")
    package_data = re.search(r"^package-data = (\[.*\])$", config, re.MULTILINE)
    if package_data is None:
        msg = "pyproject.toml has no package-data"
        raise ValueError(msg)
    files = {
        f"pyrmathcombinatorics/{name}": (HERE / "pyrmathcombinatorics" / name).read_bytes()
        for name in ["__init__.py", *ast.literal_eval(package_data.group(1))]
    }
    files[f"pyrmathcombinatorics/{library}"] = library_file(library).read_bytes()
    metadata = (
        f"Metadata-Version: 2.4\nName: pyrmathcombinatorics\nVersion: {number}\n"
        "Summary: Exact combinatorial functions over the ricemath C library.\n"
        "Requires-Python: >=3.10\nLicense-Expression: MIT OR Apache-2.0\n"
        "License-File: LICENSE-MIT\nLicense-File: LICENSE-APACHE\nLicense-File: NOTICE\n"
        "Description-Content-Type: text/markdown\n\n"
    )
    readme = (HERE / "README.md").read_text(encoding="utf-8")
    files[f"{dist}/METADATA"] = (metadata + readme).encode()
    files[f"{dist}/WHEEL"] = (
        f"Wheel-Version: 1.0\nGenerator: pyrmathcombinatorics\nRoot-Is-Purelib: false\nTag: {tag}\n"
    ).encode()
    for license_file in ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE"):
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
