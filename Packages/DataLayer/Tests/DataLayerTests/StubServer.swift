import DataLayer
import Foundation
import Synchronization

final class StubServer: HTTPTransport {
    enum Answer {
        case status(Int, body: String = "")
        case offline
    }

    private let answer: @Sendable (URLRequest) async -> Answer
    private let received = Mutex<[URLRequest]>([])

    init(_ answer: @escaping @Sendable (URLRequest) async -> Answer) {
        self.answer = answer
    }

    convenience init(_ answer: Answer) {
        self.init { _ in answer }
    }

    var requests: [URLRequest] {
        received.withLock { $0 }
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        received.withLock { $0.append(request) }
        guard case .status(let code, let body) = await answer(request), let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)
        else { throw URLError(.cannotConnectToHost) }
        return (Data(body.utf8), response)
    }
}
