#if os(iOS)
    import CoreLocation
    import Domain

    public struct CurrentPlaceFinder: PlaceFinder {
        private let timeLimit = Duration.seconds(10)

        public init() {}

        public func currentPlace() async throws(PlaceError) -> String {
            let session = CLServiceSession(authorization: .whenInUse)
            defer { session.invalidate() }
            do {
                try await waitForPermission(session)
                let location = try await location()
                let placemark = try await CLGeocoder().reverseGeocodeLocation(location).first
                let name = placeName(
                    spot: placemark?.areasOfInterest?.first ?? placemark?.name,
                    area: placemark?.subLocality ?? placemark?.locality,
                    accuracy: location.horizontalAccuracy)
                guard let name else { throw PlaceError.notFound }
                return name
            } catch {
                throw error as? PlaceError ?? .notFound
            }
        }

        // Separate from the location, so that the time limit starts after the permission alert.
        private func waitForPermission(_ session: CLServiceSession) async throws {
            for try await state in session.diagnostics where !state.authorizationRequestInProgress {
                if state.authorizationDenied || state.authorizationDeniedGlobally
                    || state.authorizationRestricted
                {
                    throw PlaceError.notAllowed
                }
                return
            }
        }

        private func location() async throws -> CLLocation {
            try await withThrowingTaskGroup(of: CLLocation.self) { group in
                group.addTask {
                    for try await update in CLLocationUpdate.liveUpdates() {
                        if let location = update.location { return location }
                    }
                    throw PlaceError.notFound
                }
                group.addTask {
                    try await Task.sleep(for: timeLimit)
                    throw PlaceError.notFound
                }
                defer { group.cancelAll() }
                guard let location = try await group.next() else { throw PlaceError.notFound }
                return location
            }
        }
    }
#endif
