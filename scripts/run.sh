#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

device=${1:-iPhone}
simulator=$(xcrun simctl list devices available | grep -F "$device" | tail -1 | grep -oE '[0-9A-F-]{36}') || {
    echo "No simulator matches \"$device\". Add one in Xcode > Settings > Components." >&2
    exit 1
}

if lsof -iTCP:8080 -sTCP:LISTEN >/dev/null; then
    echo "Port 8080 is in use. Stop the program that uses it and try again." >&2
    exit 1
fi

swift build --package-path Server
xcodebuild build -quiet -project ExpenseTracker.xcodeproj -scheme ExpenseTracker \
    -destination "platform=iOS Simulator,id=$simulator" -derivedDataPath .build/app

swift run --skip-build --package-path Server &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
until curl -s -o /dev/null http://127.0.0.1:8080/health; do
    kill -0 "$server"
    sleep 0.2
done

# Xcode 27 shows simulators in Device Hub, and earlier versions in Simulator.
open "devices://device/open?id=$simulator" 2>/dev/null ||
    open -a Simulator --args -CurrentDeviceUDID "$simulator"
xcrun simctl bootstatus "$simulator" -b >/dev/null
xcrun simctl install "$simulator" .build/app/Build/Products/Debug-iphonesimulator/ExpenseTracker.app
xcrun simctl launch "$simulator" io.github.tainguyen07.ExpenseTracker >/dev/null

echo "The app is running. Press Control-C to stop the server."
wait "$server"
