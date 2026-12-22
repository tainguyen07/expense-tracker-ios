# Expense Tracker

An iPhone and iPad app for recording personal expenses, with a small Swift server that runs on your Mac.

## Requirements

- macOS 26 with Xcode 26 or later
- An iOS 18 or later simulator

## Run

Start the server. The first build takes a few minutes.

```sh
swift run --package-path Server
```

Then open `ExpenseTracker.xcodeproj`, choose a simulator and press Run.

## Checks

```sh
scripts/check.sh
```

This lints the code, builds every layer on its own, builds the app and runs the tests. CI runs the same script.

## Architecture

| Part | Role |
| --- | --- |
| `App` | Creates the dependencies and starts the first screen |
| `Packages/Features` | SwiftUI screens and view models |
| `Packages/Domain` | Entities, rules and repository protocols |
| `Packages/DataLayer` | HTTP client and Keychain storage behind the repository protocols |
| `Packages/APIContract` | Request and response types shared by the app and the server |
| `Server` | HTTP API |

The reasons are in [docs/decisions](docs/decisions).

## Coding agents

Coding agents helped write this project. The rules they follow are in [AGENTS.md](AGENTS.md).
