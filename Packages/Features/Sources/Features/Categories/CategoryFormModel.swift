import Domain
import Foundation
import Observation

@MainActor
@Observable
final class CategoryFormModel: Identifiable {
    enum NameProblem {
        case missing, tooLong, taken
    }

    private struct Fields: Equatable {
        let name: String
        let icon: ExpenseCategory.Icon
        let tint: ExpenseCategory.Tint
    }

    var name: String {
        didSet { if name != oldValue { nameProblem = nil } }
    }
    var icon: ExpenseCategory.Icon
    var tint: ExpenseCategory.Tint
    private(set) var nameProblem: NameProblem?
    private(set) var failure: ExpenseError?
    private(set) var isSaving = false

    let isEditing: Bool
    var hasChanges: Bool { Fields(name: name, icon: icon, tint: tint) != original }

    private let original: Fields
    private let categoryID: ExpenseCategory.ID
    private let categories: any CategoryRepository

    init(editing category: ExpenseCategory? = nil, categories: any CategoryRepository) {
        self.categories = categories
        isEditing = category != nil
        categoryID = category?.id ?? UUID()
        original = Fields(
            name: category?.name ?? "", icon: category?.icon ?? .cup, tint: category?.tint ?? .brown)
        name = original.name
        icon = original.icon
        tint = original.tint
    }

    func save() async -> ExpenseCategory? {
        guard !isSaving else { return nil }
        failure = nil
        let category: ExpenseCategory
        do {
            category = try ExpenseCategory(id: categoryID, name: name, icon: icon, tint: tint)
        } catch {
            nameProblem = error == .missing ? .missing : .tooLong
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            try await categories.save(category)
            return category
        } catch {
            switch error {
            case .nameTaken: nameProblem = .taken
            case .server(let error): failure = error
            }
            return nil
        }
    }
}
