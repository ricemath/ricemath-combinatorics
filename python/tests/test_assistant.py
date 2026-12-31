"""Check the assistant catalogue in the package under test, including a wheel."""

import importlib.resources
import json
import unittest
from pathlib import Path


class AssistantResourceTests(unittest.TestCase):
    """The installed package carries the exact documented catalogue."""

    def test_catalogue_resource_matches_documentation(self) -> None:
        """Read package data through the resource API and compare its bytes."""
        resource = importlib.resources.files("pyrmathcombinatorics").joinpath("assistant.json")
        source = Path(__file__).resolve().parents[2] / "docs/assistant/functions.json"
        assert resource.read_bytes() == source.read_bytes()
        assert json.loads(resource.read_text(encoding="utf-8"))["library"] == "pyrmathcombinatorics"


if __name__ == "__main__":
    unittest.main()
