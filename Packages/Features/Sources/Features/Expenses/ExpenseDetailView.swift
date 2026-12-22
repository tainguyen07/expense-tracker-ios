import Domain
import SwiftUI

struct ExpenseDetailView: View {
    let model: ExpensesModel
    @State var expense: Expense
    @State private var form: ExpenseFormModel?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                header.listRowBackground(Color.clear)
            }
            Section {
                LabeledContent("Category", value: expense.category.name)
                LabeledContent("Date", value: expense.day.date)
                if !expense.location.isEmpty {
                    LabeledContent("Location", value: expense.location)
                }
                if !expense.notes.isEmpty { notes }
            }
            Section {
                Button("Delete Expense", action: delete)
                    .foregroundStyle(Color(.failure))
                    .frame(maxWidth: .infinity)
            }
        }
        .listSectionSpacing(.compact)
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { form = model.edit(expense) }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentColor)
        }
        .sheet(item: $form, onDismiss: reload) { form in
            ExpenseFormView(model: form, onSave: show)
        }
        .onChange(of: model.expense(expense.id)) { _, latest in
            if let latest { expense = latest }
        }
    }

    private var header: some View {
        VStack(spacing: 4) {
            CategoryIcon(category: expense.category, size: 60)
                .padding(.bottom, 8)
            Text(expense.amount.text)
                .font(.largeTitle.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(expense.title)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Notes")
            Text(expense.notes).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func show(_ edited: Expense) {
        expense = edited
        model.show(edited)
    }

    private func delete() {
        dismiss()
        Task { await model.delete(expense) }
    }

    private func reload() {
        Task { await model.load() }
    }
}
