import Domain

struct StubPlaces: PlaceFinder {
    var answer: @Sendable () async throws(PlaceError) -> String = { "Bến Thành, District 1" }

    func currentPlace() async throws(PlaceError) -> String {
        try await answer()
    }
}
