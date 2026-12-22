# 1. Layers as Swift packages

## Context

The app has to keep working when the backend, the storage or a screen changes. Folders alone do not stop a view from calling the network.

## Decision

- `Domain` holds the entities, the rules and the repository protocols. It imports Foundation only.
- `Features` holds the SwiftUI screens and their view models. It talks to `Domain`.
- `DataLayer` implements the repository protocols over HTTP and in memory.
- The app target creates the concrete repositories and passes them in.

Each layer is a separate package and is built on its own in CI, so an import that is not declared in `Package.swift` fails the build. Swift still allows system frameworks everywhere, so `scripts/check.sh` also rejects SwiftUI, URLSession and UserDefaults in `Domain`.

## Consequences

- View models are tested with an in-memory repository, without a server.
- A new screen adds files to `Features`. A new data source adds files to `DataLayer`.
- There are more manifests to maintain than in a single target. For one small screen this would not pay off.
