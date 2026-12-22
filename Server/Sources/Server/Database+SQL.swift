import Fluent
import SQLKit
import Vapor

extension Database {
    func sql() throws -> any SQLDatabase {
        guard let database = self as? any SQLDatabase else {
            throw Abort(.internalServerError, reason: "The server needs an SQL database.")
        }
        return database
    }
}
