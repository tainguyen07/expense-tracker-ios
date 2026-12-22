import Domain
import SwiftUI

struct CategoriesView: View {
    let model: CategoriesModel
    @State private var form: CategoryFormModel?
    @State private var categoryToDelete: CustomCategory?

    var body: some View {
        List {
            if let failure = model.failure {
                Section {
                    RetryNotice(failure: failure.error, detail: failure.detail, retry: model.retry)
                }
            }
            Section("Built in") {
                ForEach(ExpenseCategory.builtIn) { CategoryLabel(category: $0) }
            }
            Section("My categories") {
                if let custom = model.custom {
                    if custom.isEmpty {
                        Text("Categories you add appear here.").foregroundStyle(.secondary)
                    }
                    ForEach(custom) { row($0) }
                } else if model.failure == nil {
                    ProgressView().frame(maxWidth: .infinity)
                }
            }
        }
        .animation(.default, value: model.custom)
        .refreshable { await model.load() }
        .task { await model.load() }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { addButton }
        }
        .sheet(item: $form, onDismiss: reload) { form in
            CategoryFormView(model: form) { _ in }
        }
        .alert(
            deleteTitle, isPresented: isDeleting, presenting: categoryToDelete
        ) { category in
            Button("Delete", role: .destructive) {
                Task { await model.delete(category) }
            }
        } message: { category in
            switch model.expenseCount(in: category) {
            case 0: Text("No expense uses it.")
            case let count?:
                Text("Its ^[\(count) expense](inflect: true) will move to Other. Nothing else changes.")
            case nil: Text("Expenses that use it will move to Other. Nothing else changes.")
            }
        }
    }

    private func reload() {
        Task { await model.load() }
    }

    private func row(_ custom: CustomCategory) -> some View {
        Button {
            form = model.edit(custom.category)
        } label: {
            CategoryLabel(category: custom.category)
        }
        .swipeActions {
            Button("Delete", systemImage: "trash") { categoryToDelete = custom }
                .tint(Color(.failure))
        }
    }

    private var addButton: some View {
        AddButton(label: "New Category") { form = model.newCategory() }
    }

    private var deleteTitle: LocalizedStringKey {
        categoryToDelete.map { "Delete “\($0.category.name)”?" } ?? ""
    }

    private var isDeleting: Binding<Bool> {
        Binding {
            categoryToDelete != nil
        } set: { isShowing in
            if !isShowing { categoryToDelete = nil }
        }
    }
}

extension CategoriesModel.Failure {
    var detail: LocalizedStringResource {
        switch self {
        case .loading: "Some of your categories may be missing below."
        case .deleting(let custom, _): "“\(custom.category.name)” was not deleted."
        }
    }
}
