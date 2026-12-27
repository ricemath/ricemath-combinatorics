"""Test an extracted wheel with isolated Python and no package installation."""

import base64
import csv
import hashlib
import io
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path


def main() -> None:
    """Check wheel metadata and hashes, then run its API against the fixtures."""
    with tempfile.TemporaryDirectory() as directory, zipfile.ZipFile(sys.argv[1]) as archive:
        names = archive.namelist()
        dist = next(name.rsplit("/", 1)[0] for name in names if name.endswith("/METADATA"))
        metadata = archive.read(f"{dist}/METADATA").decode()
        assert "Requires-Python: >=3.10" in metadata
        assert "License-Expression: MIT OR Apache-2.0" in metadata
        assert "Requires-Dist:" not in metadata
        assert "Root-Is-Purelib: false" in archive.read(f"{dist}/WHEEL").decode()
        root = Path(__file__).resolve().parents[2]
        for name in ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE"):
            assert archive.read(f"{dist}/licenses/{name}") == (root / name).read_bytes()
        assert "pyrmathcombinatorics/py.typed" in names
        record = csv.reader(io.StringIO(archive.read(f"{dist}/RECORD").decode()))
        for name, digest, size in record:
            if digest:
                data = archive.read(name)
                encoded = (
                    base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
                )
                assert digest == f"sha256={encoded}"
                assert int(size) == len(data)
        archive.extractall(directory)
        sys.path.insert(0, directory)
        tests = unittest.defaultTestLoader.discover(str(Path(__file__).parent), pattern="test_*.py")
        result = unittest.TextTestRunner(verbosity=2).run(tests)
        if not result.wasSuccessful():
            sys.exit(1)


if __name__ == "__main__":
    main()
