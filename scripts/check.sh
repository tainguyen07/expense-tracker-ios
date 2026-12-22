#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")/.."

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

# Xcode 26 silences warnings in packages, so a manifest that turns them into errors does not build.
xcodebuild_strict() {
    xcodebuild "$@" SWIFT_SUPPRESS_WARNINGS=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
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

check_data() {
    swift test --package-path Packages/DataLayer -Xswiftc -warnings-as-errors
}

# Built outside the app, where a module missing from Package.swift cannot be found.
check_features() {
    (cd Packages/Features && xcodebuild_strict build -scheme Features \
        -destination 'generic/platform=iOS Simulator' -derivedDataPath ../../.build/features)
}

check_app() {
    test_app_on iPhone && test_app_on iPad
}

test_app_on() {
    local simulator
    simulator=$(xcrun simctl list devices available | grep "$1" | tail -1 | grep -oE '[0-9A-F-]{36}')
    xcrun simctl bootstatus "$simulator" -b
    xcodebuild_strict test -project ExpenseTracker.xcodeproj -scheme ExpenseTracker \
        -destination "platform=iOS Simulator,id=$simulator" -destination-timeout 300 \
        -derivedDataPath .build/app \
        -only-testing:ExpenseTrackerTests -only-testing:FeaturesTests -only-testing:ExpenseTrackerUITests
}

check_server() {
    swift test --package-path Server
}

[ $# -gt 0 ] || set -- lint purity domain contract data features app server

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
        grep -E 'error:|recorded an issue' "$logs/$name" | sort -u | head -20
        echo "The end of the log:"
        tail -40 "$logs/$name"
        failed=1
    fi
    pids=("${pids[@]:1}")
done
exit $failed
