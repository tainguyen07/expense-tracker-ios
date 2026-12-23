# Expense Tracker

An iPhone and iPad app for recording personal expenses, with a small Swift server that runs on your Mac.

[![Sign-up, the expense list, one expense, and filters on iPhone](docs/screenshots/overview-iphone.png)](docs/demo.mp4)

[Watch the demo](docs/demo.mp4) (101 seconds, sped up). There are more pictures in [docs/screenshots](docs/screenshots).

## What it does

- **Account**: register and sign in with an email and a password. Each person sees only their own expenses.
- **Expenses**: add, edit and delete, with undo. Each has a title, amount, date and category, and can have a location and notes.
- **Categories**: six to start with, and your own with a name, icon and colour.
- **Finding things**: filter by date and category, sort by date, amount or category, and see the total of what is shown.
- **Any screen**: iPhone and iPad, portrait and landscape, dark mode, and text up to the largest accessibility size.
- **Failures**: each one says what happened and what to do next. A failed save keeps what you typed, and trying again never records an expense twice.

## Run

You need a Mac with Xcode 26 or later and a simulator with iOS 18 or later. The checks were run with Xcode 26.6 and 27.3.

```sh
git clone https://github.com/tainguyen07/expense-tracker-ios.git
cd expense-tracker-ios
scripts/run.sh
```

This starts the server and opens the app in an iPhone simulator. On an M1 Mac, the first run took a little over two minutes with the server's packages already in the cache. With an empty cache, building alone took four and a half minutes, including the download. For another device, add its name: `scripts/run.sh "iPad Pro"`.

Create an account with any email address in a valid format, such as `me@example.com`, and a password of at least 8 characters. Nothing is sent to that address. To look around first, tap **Explore Sample Data**, which needs neither an account nor the server.

If the script cannot find `simctl`, the command line tools are selected instead of Xcode. Choose Xcode in Xcode > Settings > Locations > Command Line Tools.

### From Xcode

Start the server, then open `ExpenseTracker.xcodeproj` and press Run.

```sh
swift run --package-path Server
```

The server keeps its data in `expenses.sqlite`, in the folder you started it from. Stop the server and delete the file to start again.

### On your own iPhone

1. Put the iPhone and the Mac on the same Wi-Fi network.
2. Start the server so that other devices can reach it: `swift run --package-path Server Server serve --hostname 0.0.0.0`
3. In the target's build settings, set `SERVER_HOST` to your Mac's local name, such as `my-mac.local`. You can find it in System Settings > General > Sharing.
4. Choose your team under Signing & Capabilities, select the iPhone and press Run. Allow local network access when iOS asks.

The connection is plain HTTP, so use it only on a network you trust.

## Architecture

SwiftUI with MVVM on top of Clean Architecture. Each layer is a Swift package, and `scripts/check.sh` builds them one by one, so an import in the wrong direction fails.

```mermaid
flowchart LR
    App --> Features
    App --> DataLayer
    Features --> Domain
    DataLayer --> Domain
    DataLayer --> APIContract
    Server --> APIContract
    Server --> Domain
```

| Part | Role |
| --- | --- |
| `App` | Creates the dependencies and starts the first screen |
| `Packages/Features` | SwiftUI screens and view models |
| `Packages/Domain` | Entities, rules and the protocols the screens depend on |
| `Packages/DataLayer` | HTTP client, Keychain storage, current place and the in-memory sample, behind the protocols of `Domain` |
| `Packages/APIContract` | Request and response types shared by the app and the server |
| `Server` | HTTP API built with Vapor and SQLite. It filters, sorts, pages and adds up totals |

Good places to start reading:

- [`RootModel`](Packages/Features/Sources/Features/Root/RootModel.swift) decides between signing in, a real account and the sample.
- [`ExpensesModel`](Packages/Features/Sources/Features/Expenses/ExpensesModel.swift) holds the list, its filter and its pages.
- [`ExpenseRepository`](Packages/Domain/Sources/Domain/Expense/ExpenseRepository.swift) is the protocol that the HTTP client and the sample both implement.

The reasons behind the main choices are in three short records:

1. [Layers as Swift packages](docs/decisions/0001-layers-as-swift-packages.md)
2. [A local Vapor server with SQLite](docs/decisions/0002-local-vapor-server.md)
3. [Money, days and retries](docs/decisions/0003-money-days-and-retries.md)

## Checks

```sh
scripts/check.sh
```

This lints the code, builds every layer on its own, builds the app and runs the tests, including the main flow with the sample data on an iPhone and an iPad simulator. CI runs the same script on every pull request. To run one part, name it: `scripts/check.sh domain`.

Each screen was also driven on these simulators, and the pictures checked by eye:

| Device | System | Covered |
| --- | --- | --- |
| iPhone 17e | iOS 26.5 | Every screen, both orientations, dark mode, largest text, server stopped during use |
| iPad Pro 11-inch (M5) | iOS 26.5 | Every screen, both orientations, dark mode |
| iPhone SE (3rd generation) | iOS 18.5 | The main screens |

## Known limits

- The app needs the server to load and save. Without a connection, the list stays as it was last loaded and a form keeps what you typed until the server answers.
- Amounts are in Vietnamese đồng only.
- There is no password reset, because the server does not send email.
- The server is for local use: plain HTTP and no limit on sign-in attempts. A deployed one would need both HTTPS and a limit.
- Signing out without a connection signs out this device only. The server keeps the session until it expires after 30 days.
- If the session expires while a form is open, saving returns to sign-in and the form is lost.
- Not yet tried on a physical device or with VoiceOver. Xcode's accessibility audit was run on the simulators.

## Coding agents

Coding agents wrote most of the code. I set the scope, approved the screens before any code was written, and chose the approach. The agents work under the rules in [AGENTS.md](AGENTS.md). Every change goes through a pull request, and `main` accepts it only when `scripts/check.sh` passes in CI. Separate agent reviews found some of the bugs fixed along the way.

## Copyright

© 2026 tainguyen07. Shared so that the work can be reviewed. No open-source licence is granted.
