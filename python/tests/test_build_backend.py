"""Check which C library the build backend packs."""

import importlib
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

PYTHON_DIR = str(Path(__file__).resolve().parents[1])
if PYTHON_DIR not in sys.path:
    sys.path.append(PYTHON_DIR)  # append: the package under test must still shadow python/
build_backend = importlib.import_module("build_backend")


class LibraryChoiceTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        base = Path(self.temp.name)
        self.here = base / "python"
        self.root = base
        self.library = "libricemath_combinatorics_capi.so"
        self.release = self.root / "target" / "release"
        self.release.mkdir(parents=True)
        (self.release / self.library).write_bytes(b"release")
        self.packed = self.here / "pyrmathcombinatorics" / "_lib"
        self.packed.mkdir(parents=True)
        (self.packed / self.library).write_bytes(b"packed")

    def patched(self):
        return mock.patch.multiple(build_backend, HERE=self.here, ROOT=self.root)

    def test_packed_library_is_preferred(self) -> None:
        """A library in _lib is packed before the one in target/release."""
        with self.patched():
            chosen = build_backend.library_file(self.library)
        self.assertEqual(chosen, self.packed / self.library)
        self.assertEqual(chosen.read_bytes(), b"packed")

    def test_release_library_is_the_fallback(self) -> None:
        """Without a copy in _lib, the library in target/release is packed."""
        (self.packed / self.library).unlink()
        with self.patched():
            chosen = build_backend.library_file(self.library)
        self.assertEqual(chosen, self.release / self.library)
        self.assertEqual(chosen.read_bytes(), b"release")


if __name__ == "__main__":
    unittest.main()
