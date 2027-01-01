# Blood compiler faults found by the combinatorics port

This file records compiler faults found by this port, for the Blood developers.
Each section gives the smallest reproducer, the commands, the versions and the results.

## Section outline for a fault

Use one section for each fault. Include these parts:

- Reproducer: the smallest complete code block and `package.blood`.
- Commands: exact commands with the memory limit and offline variables.
- Versions: `blood --version`, operating system version and processor architecture.
- Expected output: the required result.
- Actual output: full messages without host names or private paths.
- Workaround: a tested way to avoid the fault, if one exists.
- Notes: attempted sizes and limits.

## Sequential for loops overflow the checker stack

### Reproducer

`main.blood` (complete source; 530 identical loops):

```blood
namespace repro

pub fn values() -> Vec<u64> {
    let v: Vec<u64> = []
    for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }; for x in "0|1|2|3|4|5".split("|") { v.push(1u64) }
    v
}
```

`package.blood`:

```blood
Package { name: "repro", version: "0.1.0", caps: [] }
```

### Commands

Save both code blocks in a new empty directory. Run there:

```sh
ulimit -s 8192
ulimit -v 8388608
XDG_CACHE_HOME=/tmp BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood --version
XDG_CACHE_HOME=/tmp BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check
```

### Versions

- `blood 0.0.25 (store vintage #e480e909)`
- Ubuntu 26.04.1 LTS; x86_64.

### Expected output

`ok: check`, with exit status zero. These loops have no nested control flow.

### Actual output

Signal 11. The full compiler messages follow. Addresses can change between runs.

```text
blood crash: SIGSEGV (signal 11) addr=0x7ffc73191c50 (possible stack overflow)
backtrace:
  #0 0x6210fb8c3a59
  #1 0x6210fb8bfe86
  #2 0x6210fb8ba03d
  #3 0x6210fb8ba29c
  #4 0x6210fb8bb09a
  #5 0x6210fb8aed06
  #6 0x6210fb8bb676
  #7 0x6210fb8ba29c
  #8 0x6210fb8ba9af
  #9 0x6210fb8aed06
  #10 0x6210fb8bb676
  #11 0x6210fb8ba29c
  #12 0x6210fb8ba9af
  #13 0x6210fb8aed06
  #14 0x6210fb8bb676
  #15 0x6210fb8ba29c
  #16 0x6210fb8ba9af
  #17 0x6210fb8aed06
  #18 0x6210fb8bb676
  #19 0x6210fb8ba29c
  #20 0x6210fb8ba9af
  #21 0x6210fb8aed06
  #22 0x6210fb8bb676
  #23 0x6210fb8ba29c
  #24 0x6210fb8ba9af
  #25 0x6210fb8aed06
  #26 0x6210fb8bb676
  #27 0x6210fb8ba29c
  #28 0x6210fb8ba9af
  #29 0x6210fb8aed06
  #30 0x6210fb8bb676
  #31 0x6210fb8ba29c
  #32 0x6210fb8ba9af
  #33 0x6210fb8aed06
  #34 0x6210fb8bb676
  #35 0x6210fb8ba29c
  #36 0x6210fb8ba9af
  #37 0x6210fb8aed06
  #38 0x6210fb8bb676
  #39 0x6210fb8ba29c
  #40 0x6210fb8ba9af
  #41 0x6210fb8aed06
  #42 0x6210fb8bb676
  #43 0x6210fb8ba29c
  #44 0x6210fb8ba9af
  #45 0x6210fb8aed06
  #46 0x6210fb8bb676
  #47 0x6210fb8ba29c
  #48 0x6210fb8ba9af
  #49 0x6210fb8aed06
  #50 0x6210fb8bb676
  #51 0x6210fb8ba29c
  #52 0x6210fb8ba9af
  #53 0x6210fb8aed06
  #54 0x6210fb8bb676
  #55 0x6210fb8ba29c
  #56 0x6210fb8ba9af
  #57 0x6210fb8aed06
  #58 0x6210fb8bb676
  #59 0x6210fb8ba29c
  #60 0x6210fb8ba9af
  #61 0x6210fb8aed06
  #62 0x6210fb8bb676
  #63 0x6210fb8ba29c
```

### Workaround

Split the loops into private functions with at most 40 loops each.
Collect their results in a short entry function. The replay inventory uses this form.
The native check, 57 live tests, lint and 3321-line replay pass with this form.

### Notes

Tested 40 through 400 loops over a one-item array: all passed.
With the string split above, 480 loops passed and 560 crashed.
Binary reduction found 529 passed and 530 crashed with an 8192 KiB stack.
The source above uses semicolons to fit the complete program in a small code block.
It also crashed. The full replay inventory first showed this fault.
No failing Blood source is kept in the package.

## Calibrated benchmark checksums reject unchanged work

### Reproducer

`main.blood` (complete source):

```blood
namespace checksum

pub fn bench_count(mut b: std.perf.Bencher) -> u64 {
    let acc = 0u64
    while b.step() { acc = acc.wrapping_add(1u64.black_box()) }
    acc
}
```

`package.blood`:

```blood
Package { name: "checksum", caps: [] }
```

### Commands

Save the two files in an empty work directory. Run there:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
nice -n 10 blood --version
nice -n 10 blood bench --samples 1 --warmup-ms 0 --min-ms 1 --save short
nice -n 10 blood bench --samples 1 --warmup-ms 0 --min-ms 20 --compare short
```

### Versions

- `blood 0.0.25 (store vintage #e480e909)`
- Ubuntu 26.04.1 LTS; x86_64.

### Expected output

The unchanged function does the same work per iteration. A timing comparison
must either account for the iteration count or explain that the returned
checksum must be independent of calibration. An iteration sum is not stable.

### Actual output

The save exits zero. The comparison exits 1. Benchmark output and the complete
comparison diagnostic follow. Cache-location notices are omitted.

```text
name                  median ns/iter  p95 ns/iter  peak RSS
-----------------------------------------------------------
checksum.bench_count            3.29         3.29   2.0 MiB
bench: 1 benchmark (-O3)
saved baseline: .blood/bench/short.jsonl
name                  median ns/iter  p95 ns/iter  peak RSS
-----------------------------------------------------------
checksum.bench_count            3.84         3.84   2.0 MiB
bench: 1 benchmark (-O3)
CHECKSUM_MISMATCH checksum.bench_count baseline expected=1529173 got=24466773
```

### Workaround

For the existing iteration-sum benchmarks, run independent `--save` commands
and compare their reported median timings. Verify function results with the
independent Rust table replay. Do not interpret this checksum diagnostic as a
numerical mismatch. Keep the original benchmark inputs and workload for the
before/after measurements. A new benchmark can instead return a stable result
and use `black_box()` on each computed output.

### Notes

This is a benchmark comparison limitation, not evidence of a code-generation
fault. The one-function reproducer needs no library, allocation or capability.
The 24-function suite also reports this diagnostic with default calibration.
It reports it for unchanged functions as well as faster functions. Two repeated
post-change timings and the 3896-line replay are used to check this task.
No failing Blood file is added to the workspace.
