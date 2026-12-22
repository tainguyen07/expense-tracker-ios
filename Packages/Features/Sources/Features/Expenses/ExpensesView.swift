import Domain
import SwiftUI

struct ExpensesView: View {
    @State private var model: ExpensesModel
    @State private var form: ExpenseFormModel?
    @Environment(\.scenePhase) private var scenePhase

    private let account: Account
    private let signOut: () async -> Void

    init(
        account: Account, expenses: any ExpenseRepository, places: any PlaceFinder,
        signOut: @escaping () async -> Void
    ) {
        self.account = account
        self.signOut = signOut
        _model = State(
            initialValue: ExpensesModel(expenses: expenses, places: places) {
                CalendarDay(.now, in: .current)
            })
    }

    var body: some View {
        NavigationStack {
            content
                .safeAreaInset(edge: .bottom) {
                    if let expense = model.deleted, model.failedChange == nil {
                        UndoBar(undo: undoDelete, expire: model.forgetDeleted)
                            .id(expense.id)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.default, value: model.deleted)
                .background(Color(.systemGroupedBackground))
                .navigationTitle("Expenses")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { accountMenu }
                    ToolbarItem(placement: .topBarTrailing) { addButton }
                }
                .navigationDestination(for: Expense.self) { expense in
                    ExpenseDetailView(model: model, expense: expense)
                }
        }
        .task(id: scenePhase) {
            if scenePhase == .active { await model.load() }
        }
        .sheet(item: $form, onDismiss: reload) { form in
            ExpenseFormView(model: form)
        }
        .alert(
            failedChangeTitle, isPresented: isShowingFailedChange, presenting: model.failedChange
        ) { change in
            Button("Try Again") {
                Task { await model.retry(change) }
            }
            Button("Cancel", role: .cancel, action: reload)
        } message: { change in
            Text(change.error.message)
        }
    }

    private var failedChangeTitle: LocalizedStringKey {
        switch model.failedChange {
        case .delete(let expense, _): "Can’t delete “\(expense.title)”"
        case .undo(let expense, _): "Can’t restore “\(expense.title)”"
        case nil: ""
        }
    }

    private var isShowingFailedChange: Binding<Bool> {
        Binding {
            model.failedChange != nil
        } set: { isShowing in
            if !isShowing { model.failedChange = nil }
        }
    }

    @ViewBuilder private var content: some View {
        if let list = model.list {
            expenses(list)
        } else if let failure = model.failure {
            ContentUnavailableView {
                Label("Can’t load your expenses", systemImage: failure.symbol)
            } description: {
                Text(failure.message)
            } actions: {
                Button("Try Again", action: reload).buttonStyle(.bordered)
            }
        } else {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func expenses(_ list: ExpenseList) -> some View {
        List {
            if let failure = model.failure {
                Section {
                    StaleListNotice(failure: failure, retry: model.load)
                        .listRowBackground(Color(.notice))
                }
            }
            if !list.expenses.isEmpty {
                Section { total(of: list) }
            }
            ForEach(model.days) { day in
                Section {
                    ForEach(day.expenses) { expense in
                        NavigationLink(value: expense) { ExpenseRow(expense: expense) }
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    Task { await model.delete(expense) }
                                }
                            }
                    }
                } header: {
                    header(of: day)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .listSectionSpacing(.compact)
        .refreshable { await model.load() }
        .overlay {
            if list.expenses.isEmpty { emptyState }
        }
        .animation(.default, value: list)
    }

    private func total(of list: ExpenseList) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("All expenses")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(list.total.text)
                .font(.title.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("^[\(list.count) expense](inflect: true)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func header(of day: ExpensesModel.Day) -> some View {
        HStack {
            Text(day.day.title(today: model.today))
            Spacer()
            Text(day.total.text).monospacedDigit()
        }
        .font(.subheadline.weight(.semibold))
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No expenses yet", systemImage: "doc.text")
        } description: {
            Text("Add your first expense to see it here.")
        } actions: {
            Button(action: add) {
                Text("Add Expense")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(.onAccent))
                    .padding(.horizontal, 12)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var addButton: some View {
        Button(action: add) {
            Image(systemName: "plus").foregroundStyle(Color(.onAccent))
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Add Expense")
        .disabled(model.list == nil)
    }

    private var accountMenu: some View {
        Menu("Account", systemImage: "person") {
            Section(account.email.rawValue) {
                Button("Sign Out", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    Task { await signOut() }
                }
            }
        }
    }

    private func add() {
        form = model.newExpense()
    }

    private func undoDelete() {
        Task { await model.undoDelete() }
    }

    private func reload() {
        Task { await model.load() }
    }
}
