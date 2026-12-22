public protocol PlaceFinder: Sendable {
    func currentPlace() async throws(PlaceError) -> String
}

public enum PlaceError: Error {
    case notAllowed
    case notFound
}
