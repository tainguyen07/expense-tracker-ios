# 1. Layers as Swift packages

## Context

The app has to keep working when the backend, the storage or a screen changes. Folders alone do not stop a view from calling the network.

## Decision

- `Domain` holds the entities, the rules and the repository protocols. It imports Foundation only.
- `Features` holds the SwiftUI screens and their view models. It talks to `Domain`.
- `DataLayer` implements the repository protocols over HTTP, keeps the session token in the Keychain and asks Core Location for the current place. `Features` only receives an `Account`, never the token.
- `APIContract` holds the request and response types. The server and `DataLayer` both import it, so a renamed field breaks the build and not the app.
- The app target creates the concrete repositories and passes them in.

Each layer is a separate package and is built on its own in CI, so an import that is not declared in `Package.swift` fails the build. Swift still allows system frameworks everywhere, so `scripts/check.sh` also rejects SwiftUI, URLSession and UserDefaults in `Domain`.

## Consequences

- View models are tested with an in-memory repository, without a server.
- A new screen adds files to `Features`. A new data source adds files to `DataLayer`.
- The Keychain needs a signed app, so its test lives in `AppTests` and runs in a simulator.
- There are more manifests to maintain than in a single target. For one small screen this would not pay off.
