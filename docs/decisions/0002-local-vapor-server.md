# 2. A local Vapor server with SQLite

## Context

The app needs registration, sign in and private data for each user. The brief accepts any backend and does not ask for a deployment. A reviewer should be able to run everything from a clone, with no account to create.

## Decision

A Vapor 4 server that stores data in SQLite and starts with `swift run`. The server filters, sorts, pages and adds up totals.

Firebase was the main alternative. It would mean less code, but a reviewer would depend on someone else's project, and the access rules would live outside this repository. Vapor 5 is still in beta.

## Consequences

- One language and one toolchain for the app and the server.
- The app loads one page at a time, so a long history does not slow the list down.
- SQLite allows one writer at a time. Running several server instances would need PostgreSQL, which Fluent supports with a different driver.
- The first build compiles Vapor and takes a few minutes.
- A physical iPhone cannot reach `localhost` on the Mac, so the address is a build setting, `SERVER_HOST`.
- The server speaks plain HTTP, and the app allows that only for local addresses. A deployed server would need HTTPS.
