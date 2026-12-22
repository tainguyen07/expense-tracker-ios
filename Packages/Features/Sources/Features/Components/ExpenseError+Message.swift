import Domain
import Foundation

extension ExpenseError {
    var message: LocalizedStringResource {
        switch self {
        case .serverUnreachable: "Can’t reach the server."
        case .unexpectedResponse: "Something went wrong on the server."
        }
    }
}
