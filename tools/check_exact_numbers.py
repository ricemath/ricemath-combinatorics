# Exact numbers use integer fractions; cited marks measurements, exact-ok marks limits or constant tables.
"""Check Rust decimal literals without rounding their decimal values."""

from fractions import Fraction


def check_text(text: str, path: str) -> list[str]:
    """Return diagnostics for unmarked, inexact decimal literals."""
    del text, path
    return []


def self_test() -> None:
    """Check the required rejection before implementing the scanner."""
    expected = "case.rs:2: literal 0.3333333333333333 is not exact; use a fraction or mark"
    errors = check_text("fn f() {\n let x = 0.3333333333333333;\n}", "case.rs")
    if errors != [expected]:
        msg = f"expected {expected!r}, got {errors!r}"
        raise AssertionError(msg)


if __name__ == "__main__":
    self_test()
