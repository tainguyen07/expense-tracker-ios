import Domain
import Observation

@MainActor
@Observable
final class CategoriesModel {
    enum Failure: Equatable {
        case loading(ExpenseError)
        case deleting(CustomCategory, ExpenseError)

        var error: ExpenseError {
            switch self {
            case .loading(let error), .deleting(_, let error): error
            }
        }
    }

    private(set) var failure: Failure?

    private let categories: any CategoryRepository
    private var loaded: [CustomCategory]?
    private var deleted: Set<CustomCategory.ID> = []
    private var latestLoad = 0
    private var isUpToDate = false
    private var beingDeleted: Set<CustomCategory.ID> = []

    init(categories: any CategoryRepository) {
        self.categories = categories
    }

    var custom: [CustomCategory]? {
        loaded?.filter { !deleted.contains($0.id) && !beingDeleted.contains($0.id) }
    }

    /// Also has the categories whose delete the server has not confirmed yet.
    var existing: [ExpenseCategory]? {
        loaded.map { ExpenseCategory.builtIn + $0.filter { !deleted.contains($0.id) }.map(\.category) }
    }

    var all: [ExpenseCategory] {
        ExpenseCategory.builtIn + (custom ?? []).map(\.category)
    }

    func choices(including chosen: ExpenseCategory) -> [ExpenseCategory] {
        let choices = all
        return choices.contains { $0.id == chosen.id } ? choices : choices + [chosen]
    }

    var isDeleting: Bool { !beingDeleted.isEmpty }

    /// `nil` when the number may have changed since the last load.
    func expenseCount(in category: CustomCategory) -> Int? {
        isUpToDate ? loaded?.first { $0.id == category.id }?.expenseCount : nil
    }

    func newCategory() -> CategoryFormModel {
        CategoryFormModel(categories: categories)
    }

    func edit(_ category: ExpenseCategory) -> CategoryFormModel {
        CategoryFormModel(editing: category, categories: categories)
    }

    func load() async {
        latestLoad += 1
        let load = latestLoad
        isUpToDate = false
        do {
            let list = try await categories.list()
            guard load == latestLoad else { return }
            loaded = list
            isUpToDate = true
            if !hasFailedDelete { failure = nil }
        } catch {
            guard load == latestLoad, !Task.isCancelled else { return }
            if !hasFailedDelete { failure = .loading(error) }
        }
    }

    var hasFailedDelete: Bool {
        if case .deleting = failure { true } else { false }
    }

    func delete(_ category: CustomCategory) async {
        beingDeleted.insert(category.id)
        failure = nil
        defer { beingDeleted.remove(category.id) }
        do {
            try await categories.delete(category.id)
            deleted.insert(category.id)
        } catch {
            failure = .deleting(category, error)
        }
    }

    func retry() async {
        switch failure {
        case .loading: await load()
        case .deleting(let category, _): await delete(category)
        case nil: break
        }
    }
}
