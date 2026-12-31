I will inspect the existing number-forms tool, gate wiring, and retained review state at the declared source head.
I will create the requested tool from the supplied text, changing only the specified callback-aware FUNCTION pattern if needed.
I will preserve the repository's part-file workflow for joined files and avoid fixture changes.
I will run the focused tool check and available lint checks; the launcher explicitly forbids running the whole gate.
I confirmed the declared base has the number-forms gate part and AGENTS section, but no generator file or module lists.
The whole gate is explicitly prohibited by the launcher; I will run the generator check and isolated lint commands only.
The focused --check succeeds with no lists; Ruff formatted the new file. The repository lint checker currently stops because its ruff-baseline.toml differs from installed Ruff output.
Next I will run focused Rust formatting/Clippy and inspect the final diff; the full gate remains off limits in this environment.
