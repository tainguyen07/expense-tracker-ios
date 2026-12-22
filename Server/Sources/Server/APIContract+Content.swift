import APIContract
import Vapor

extension CredentialsRequest: @retroactive Content {}
extension SessionResponse: @retroactive Content {}
extension SaveExpenseRequest: @retroactive Content {}
extension ExpenseResponse: @retroactive Content {}
extension ExpenseListResponse: @retroactive Content {}
extension SaveCategoryRequest: @retroactive Content {}
extension CategoryListResponse: @retroactive Content {}
