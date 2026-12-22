#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")/.."

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

# Xcode 26 silences warnings in packages, so a manifest that turns them into errors does not build.
build_for_simulator() {
    xcodebuild -destination 'generic/platform=iOS Simulator' -quiet "$@" \
        CODE_SIGNING_ALLOWED=NO SWIFT_SUPPRESS_WARNINGS=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES build
}

check_lint() {
    git ls-files -co --exclude-standard '*.swift' | xargs swift format lint --strict --parallel
}

# Swift lets any target import SwiftUI or use URLSession, so the compiler cannot keep Domain pure.
check_purity() {
    ! grep -rnE '^ *(@[a-zA-Z]+ +)?import +|URLSession|UserDefaults' Packages/Domain/Sources |
        grep -vE ':import Foundation$' | sed 's/^/error: not allowed in Domain: /' | grep .
}

check_domain() {
    swift test --package-path Packages/Domain -Xswiftc -warnings-as-errors
}

check_contract() {
    swift build --package-path Packages/APIContract -Xswiftc -warnings-as-errors
}

# Built outside the app, where a module missing from Package.swift cannot be found.
check_features() {
    (cd Packages/Features && build_for_simulator -scheme Features -derivedDataPath ../../.build/features)
}

check_app() {
    build_for_simulator -project ExpenseTracker.xcodeproj -scheme ExpenseTracker -derivedDataPath .build/app
}

check_server() {
    swift test --package-path Server
}

[ $# -gt 0 ] || set -- lint purity domain contract features app server

pids=()
for name in "$@"; do
    "check_$name" >"$logs/$name" 2>&1 &
    pids+=($!)
done

failed=0
for name in "$@"; do
    if wait "${pids[0]}"; then
        echo "ok    $name"
    else
        echo "FAIL  $name"
        grep -E 'error:|recorded an issue' "$logs/$name" | sort -u | head -20 | grep . || tail -20 "$logs/$name"
        failed=1
    fi
    pids=("${pids[@]:1}")
done
exit $failed
