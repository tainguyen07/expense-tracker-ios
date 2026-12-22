import Domain
import SwiftUI

struct CategoryPicker: View {
    @Binding var selection: ExpenseCategory
    let model: CategoriesModel
    @State private var form: CategoryFormModel?
    @State private var hasCreated = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if let failure = model.failure {
                Section {
                    RetryNotice(failure: failure.error, detail: failure.detail, retry: model.retry)
                }
            }
            Section {
                ForEach(model.choices(including: selection)) { category in
                    let isChosen = category.id == selection.id
                    Button {
                        selection = category
                        dismiss()
                    } label: {
                        CategoryLabel(category: category, isChosen: isChosen)
                    }
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
            Section {
                Button {
                    form = model.newCategory()
                } label: {
                    HStack(spacing: 12) {
                        IconTile(symbol: "plus", color: .accentColor, size: 36)
                        Text("New Category").fontWeight(.semibold)
                    }
                }
            }
        }
        .listSectionSpacing(.compact)
        .animation(.default, value: model.custom)
        .task { await model.load() }
        .navigationTitle("Category")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $form, onDismiss: leaveOrReload) { form in
            CategoryFormView(model: form) { created in
                selection = created
                hasCreated = true
            }
        }
    }

    private func leaveOrReload() {
        if hasCreated { dismiss() } else { Task { await model.load() } }
    }
}
