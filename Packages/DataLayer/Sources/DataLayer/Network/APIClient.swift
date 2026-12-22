import Foundation

struct APIClient {
    enum Failure: Error {
        case unreachable
        case refused(status: Int)
    }

    let server: URL
    let transport: any HTTPTransport

    func send(
        _ method: String, _ path: String, body: Data? = nil, token: String? = nil
    ) async throws(Failure) -> Data {
        var request = URLRequest(url: server.appending(path: path), timeoutInterval: 15)
        request.httpMethod = method
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        guard let (data, response) = try? await transport.data(for: request),
            let status = (response as? HTTPURLResponse)?.statusCode
        else { throw .unreachable }
        guard 200..<300 ~= status else { throw .refused(status: status) }
        return data
    }
}
