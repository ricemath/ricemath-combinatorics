Read the project plan and source rules before edits.
Check the Python review findings against the existing package and tests.
Reuse shared adapters and test all public exports without removing API functions.
Run the focused Python tests and the offline project gate.
The export regression failed first, then passed after explicit exports and shared adapters. All six wheel tests pass, including fixtures and four threads. Check review tools and the full gate next.
