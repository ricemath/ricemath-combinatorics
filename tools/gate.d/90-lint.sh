# One lint script for the languages other than Rust and Python. A missing tool is an error.
step "Lint of all languages: sh tools/lint.sh --all"
sh tools/lint.sh --all
