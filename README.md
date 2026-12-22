# Expense Tracker

An iPhone and iPad app for recording personal expenses, with a small Swift server that runs on your Mac.

![The expense list, a filled form, input errors, a save without a connection and a list that may be out of date, on iPhone](docs/screenshots/expenses-iphone.png)

## Requirements

- macOS 26 with Xcode 26 or later
- An iOS 18 or later simulator

## Run

```sh
scripts/run.sh
```

This starts the server and opens the app in an iPhone simulator. The first build takes a few minutes. For another device, add its name: `scripts/run.sh "iPad Pro"`.

To run from Xcode, start the server yourself, then open `ExpenseTracker.xcodeproj` and press Run.

```sh
swift run --package-path Server
```

### On your own iPhone

1. Put the iPhone and the Mac on the same Wi-Fi network.
2. Start the server so that other devices can reach it: `swift run --package-path Server Server serve --hostname 0.0.0.0`
3. In the target's build settings, set `SERVER_HOST` to your Mac's local name, such as `my-mac.local`. You can find it in System Settings > General > Sharing.
4. Choose your team under Signing & Capabilities, select the iPhone and press Run. Allow local network access when iOS asks.

The connection is plain HTTP, so use it only on a network you trust.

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
| `Packages/Domain` | Entities, rules and the protocols the screens depend on |
| `Packages/DataLayer` | HTTP client, Keychain storage and current place, behind the protocols of `Domain` |
| `Packages/APIContract` | Request and response types shared by the app and the server |
| `Server` | HTTP API |

The reasons are in [docs/decisions](docs/decisions).

## Coding agents

Coding agents helped write this project. The rules they follow are in [AGENTS.md](AGENTS.md).
