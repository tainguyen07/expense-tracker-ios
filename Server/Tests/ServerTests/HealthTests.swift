import Testing
import VaporTesting

struct HealthTests {
    @Test func reportsThatTheServerIsReady() async throws {
        try await withServer { app in
            let response = try await app.testing().sendRequest(.GET, "health")
            #expect(response.status == .ok)
        }
    }
}
