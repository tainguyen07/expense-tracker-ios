# Working in this repository

`scripts/check.sh` must pass before a change is done. CI runs the same script.

## Layers

- `Domain` imports Foundation only.
- `Features` talks to `Domain` protocols and never imports `DataLayer`.
- The app target is the only place that creates concrete repositories.
- Add a use case when there is a business rule to hold, not to forward a call.

## Code

- Money is a whole number of minor units in `Money`, never `Double`.
- An expense date is a calendar day, not an instant.
- No force unwrap, no `try!`, no singletons. Pass dependencies through `init`.
- Every error a user can hit has a message and a next step.
- Write a comment only for a constraint the code cannot show.

## Tests

- A behaviour change ships with its test in the same commit.
- A bug fix starts with a test that fails without it.
- Never delete, skip or loosen a test to get a green build.

## Commits and pull requests

- One idea per commit, and every commit passes the checks on its own.
- The subject says what changed. The body says why, when that is not obvious.
- One feature per pull request, with its acceptance criteria in the description.

## Coding agents

- Ask before adding a dependency or changing a public API.
- Report what was run and what was not.
- Open the pull request and stop. Merge only when the owner asks.
