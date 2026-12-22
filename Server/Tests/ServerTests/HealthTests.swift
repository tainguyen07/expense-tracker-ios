import Testing
import VaporTesting

@testable import Server

struct HealthTests {
    @Test func reportsThatTheServerIsReady() async throws {
        try await withApp(configure: configure) { app in
            try await app.testing().test(.GET, "health") { response async in
                #expect(response.status == .ok)
            }
        }
    }
}
