# Assistant catalogue

`functions.json` describes each plain public function in `pyrmathcombinatorics`.
It includes the two permutation aliases and the five iterator helpers.
The entries are sorted by function name. There are eight groups.
`questions.tsv` holds 32 plain-language questions. Each answer must occur in the
first three results of the supplied word search.

The function guide, Python documentation and bibliography supply the facts.
All inputs and outputs are dimensionless. Their unit is `1`.
A list has that unit for each item. A Boolean has that unit for its truth value.
Each `next_` function returns a list or `null` at the end.
The iterator examples show all yielded lists, including the supplied start.
`whole_task` is false for a single successor step. The other entries answer a
whole question in one call, including a call that returns an iterator.
There are no suffixed forms in the current Python package.

A `source` is an existing bibliography work key, `definition`, or `derivation`.
A work key retains the status in `docs/bibliography/functions.toml`.
It does not mean that the cited work was read or that a citation gap was closed.
No new outside source was used for this catalogue.
The Python docstring examples supply the arguments. The checker supplies their
results. Each result agrees with its documented Python example.

To update the examples, build the C library as shown in `python/README.md`.
Make that library available in `python/pyrmathcombinatorics/`, beside
`__init__.py`, then run:

```sh
PYTHONPATH=python python3 tools/check_assistant.py pyrmathcombinatorics --write
PYTHONPATH=python python3 tools/check_assistant.py pyrmathcombinatorics --self-test
PYTHONPATH=python python3 tools/check_assistant.py pyrmathcombinatorics
```

`--write` writes both copies. It does not change the search questions.
If a question fails, improve the summary or the other names.
The supplied checker also rejects a question that contains its function name.

The wheel backend reads `package-data` in `python/pyproject.toml`.
It packs `assistant.json` beside `__init__.py`.
`python/tests/test_assistant.py` reads this resource with `importlib.resources`.
The wheel runner checks it against the documentation bytes.
`mw-test tests/assistant.mjs` runs the checker, its fault tests and the wheel tests.
The gate runs the two checker modes with the wheel's own C library.
