---
name: build-feature
description: Builds one feature from acceptance criteria to an open pull request. Use for any change that a user of the app will notice.
---

1. Write the acceptance criteria as a list, including the empty, error and offline cases. Stop and ask if one is unclear.
2. Work from the inside out: `Domain`, then the server, then `DataLayer`, then `Features`.
3. For each criterion, write the test first and watch it fail for the expected reason.
4. Commit one idea at a time, with its test.
5. Prove that every commit stands alone: `git rebase --exec scripts/check.sh main`.
6. Write the diff with `mkdir -p .review && git diff main... > .review/diff.patch`. Give the `reviewer` agent that path and the criteria, without explaining the solution.
7. Reproduce each finding with a failing test before fixing it. Say why if you reject one.
8. Open the pull request with the criteria, the test that proves each one, and what was not tested. Show a new screen as it is and a changed screen before and after. Then stop.
