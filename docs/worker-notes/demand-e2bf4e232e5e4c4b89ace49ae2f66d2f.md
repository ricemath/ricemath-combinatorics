I will inspect the scoped number-form tool and gate configuration.
I will compare the current tool with the task’s supplied full source and avoid unrelated changes.
I will run focused checks only; the whole gate is reserved for merge tests.
The gate part already adds the requested number-form check; joined gate file is not edited.
The current generator is only a short list checker, so it does not meet the supplied whole-tool requirement.
Next I am checking repository test expectations and the existing row conventions before replacing it.
The current `--check` succeeds after joining parts; lint standard and Ruff also pass.
The supplied replacement is roughly 680 lines, but the available checkout and dependency commit both hold only the short checker.
I am preserving existing gate writer part and documenting the source mismatch while checking whether task criteria can be proven locally.
The focused lint and stale-list checks pass; they do not prove the replacement generator behavior.
I did not replace the short checker because source-copy fidelity is required and no independently checked copy exists in this checkout.
Final state: requested gate writer part remains intact; generator replacement is still required.
