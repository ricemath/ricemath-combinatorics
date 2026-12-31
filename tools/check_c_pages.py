"""Compile and run each complete C program of docs/c-api.md; compare its output with the page.

Usage: check_c_pages.py LIBRARY_DIR_OR_STATIC_LIBRARY
A complete program is a ```c block with `int main`. The block `Output:` after it has its output.
The check fails when the page has no complete program.
"""

import asyncio
import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PAGE = ROOT / "docs" / "c-api.md"
BLOCK = re.compile(r"```c\n(.*?)```(?:\s*Output:\s*```text\n(.*?)```)?", re.DOTALL)


async def run(program: str, *args: str) -> tuple[int, str, str]:
    """Run a program; return its exit code, its output and its error text."""
    pipe = asyncio.subprocess.PIPE
    done = await asyncio.create_subprocess_exec(program, *args, stdout=pipe, stderr=pipe)
    out, err = await done.communicate()
    return done.returncode or 0, out.decode(), err.decode()


def main() -> None:
    """Check each complete program of the page."""
    library = sys.argv[1]
    text = PAGE.read_text(encoding="utf-8")
    programs = [(code, out) for code, out in BLOCK.findall(text) if "int main" in code]
    if not programs:
        sys.exit("docs/c-api.md has no complete C program")
    errors = []
    with tempfile.TemporaryDirectory() as folder:
        for number, (text_c, expected) in enumerate(programs, 1):
            source, binary = Path(folder, f"page{number}.c"), Path(folder, f"page{number}")
            source.write_text(text_c, encoding="utf-8")
            code, _, err = asyncio.run(
                run(
                    *("cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-pedantic"),
                    *("-I", str(ROOT / "capi" / "include"), str(source), library),
                    *("-ldl", "-lpthread", "-lm", "-o", str(binary)),
                )
            )
            if code:
                errors.append(f"program {number} does not compile:\n{err}")
                continue
            code, out, _ = asyncio.run(run(str(binary)))
            if not expected:
                errors.append(f"program {number} has no output block")
            elif code or out != expected:
                errors.append(f"program {number} output differs:\n{out}")
    if errors:
        sys.exit("\n".join(errors))
    print(f"c pages: good, {len(programs)} programs")


if __name__ == "__main__":
    main()
