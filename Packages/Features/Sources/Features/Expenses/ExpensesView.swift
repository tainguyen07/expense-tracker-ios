import Domain
import SwiftUI

struct ExpensesView: View {
    private static let top = "top"

    @State private var model: ExpensesModel
    @State private var categories: CategoriesModel
    @Environment(\.scenePhase) private var scenePhase

    private let account: Account
    private let signOut: () async -> Void

    init(
        account: Account, expenses: any ExpenseRepository, categories: any CategoryRepository,
        places: any PlaceFinder, signOut: @escaping () async -> Void
    ) {
        self.account = account
        self.signOut = signOut
        _model = State(
            initialValue: ExpensesModel(expenses: expenses, places: places) {
                CalendarDay(.now, in: .current)
            })
        _categories = State(initialValue: CategoriesModel(categories: categories))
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
                    ToolbarItem(placement: .topBarLeading) { accountButton }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        filterButton
                        addButton
                    }
                }
                .navigationDestination(for: Expense.self) { expense in
                    ExpenseDetailView(model: model, expense: expense)
                }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await loadEverything()
        }
        .onChange(of: model.filter) {
            Task { await model.load() }
        }
        .onChange(of: categories.existing) { _, existing in
            if let existing { model.keepOnly(existing) }
        }
        .sheet(isPresented: $model.isShowingFilter) {
            FilterView(model: model, categories: categories)
        }
        .sheet(item: $model.form, onDismiss: reload) { form in
            ExpenseFormView(model: form, categories: categories) {
                model.show($0, isNew: !form.isEditing)
            }
        }
        .sheet(isPresented: $model.isShowingAccount, onDismiss: reload) {
            AccountView(account: account, categories: categories, signOut: signOut)
        }
        .alert(
            failureTitle, isPresented: isShowingFailure, presenting: model.failureToShow
        ) { change in
            Button("Try Again") {
                Task { await model.retry(change) }
            }
            Button("Cancel", role: .cancel, action: reload)
        } message: { change in
            Text(change.error.message)
        }
    }

    private var failureTitle: LocalizedStringKey {
        switch model.failureToShow {
        case .delete(let expense, _): "Can’t delete “\(expense.title)”"
        case .undo(let expense, _): "Can’t restore “\(expense.title)”"
        case nil: ""
        }
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            model.failureToShow != nil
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
        ScrollViewReader { proxy in
            rows(of: list)
                .onChange(of: model.shownFilter) { proxy.scrollTo(Self.top) }
                .opacity(isWaiting ? 0.5 : 1)
                .animation(.default, value: isWaiting)
        }
    }

    private func rows(of list: ExpenseList) -> some View {
        List {
            if let failure = model.failure {
                Section {
                    RetryNotice(
                        failure: failure, detail: "Showing the last loaded list.",
                        retry: loadEverything)
                }
            } else if !categories.hasFailedDelete, let failure = categories.failure {
                Section {
                    RetryNotice(
                        failure: failure.error, detail: failure.detail, retry: categories.retry)
                }
            }
            if !list.expenses.isEmpty {
                Section { total(of: list).id(Self.top) }
            }
            Section {
                CategoryChips(chosen: $model.filter.categories, categories: categories.all)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            if model.shownFilter.order.isByAmount, !list.expenses.isEmpty {
                Section {
                    ForEach(list.expenses) { expense in
                        row(expense, day: expense.day.shortTitle(today: model.today))
                    }
                } header: {
                    orderHeader
                }
            } else {
                ForEach(model.days) { day in
                    Section {
                        ForEach(day.expenses) { row($0) }
                    } header: {
                        header(of: day)
                    }
                }
            }
            if let next = list.next {
                Section { nextPage(next) }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .listSectionSpacing(.compact)
        .refreshable { await loadEverything() }
        .overlay {
            if list.expenses.isEmpty && list.next == nil { emptyState }
        }
        .animation(.default, value: list)
    }

    private func row(_ expense: Expense, day: String? = nil) -> some View {
        NavigationLink(value: expense) { ExpenseRow(expense: expense, day: day) }
            .swipeActions {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    Task { await model.delete(expense) }
                }
            }
    }

    @ViewBuilder private func nextPage(_ next: String) -> some View {
        if let failure = model.moreFailure {
            RetryNotice(
                failure: failure, detail: "The rest of the list is not loaded.", retry: model.loadMore)
        } else {
            ProgressView()
                .id(next)
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .task(id: next) { await model.loadMore() }
        }
    }

    private func total(of list: ExpenseList) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            periodTitle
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
            if let total = day.total { Text(total.text).monospacedDigit() }
        }
        .font(.subheadline.weight(.semibold))
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var periodTitle: Text {
        let period = model.shownFilter.title(of: model.shownDays)
        let categories = model.shownFilter.categories.count
        return categories == 0
            ? Text(period) : Text("\(period) · ^[\(categories) category](inflect: true)")
    }

    private var orderHeader: some View {
        HStack {
            Text(model.shownFilter.order.title)
            Spacer()
            Button("Reset") { model.filter.order = .newestFirst }
                .foregroundStyle(Color.accentColor)
        }
        .font(.subheadline.weight(.semibold))
        .textCase(nil)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(model.shownFilter.emptyTitle, systemImage: "doc.text")
        } description: {
            Text(model.shownFilter.emptyAdvice)
        } actions: {
            Button(action: add) {
                Text("Add Expense")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(.onAccent))
                    .padding(.horizontal, 12)
            }
            .buttonStyle(.borderedProminent)
            if !model.shownFilter.showsEverything {
                Button("Show All Expenses") { model.filter = ExpenseFilter(period: .all) }
            }
        }
    }

    private var isWaiting: Bool { model.isOutdated && model.failure == nil }

    private var filterButton: some View {
        Button("Filter & Sort", systemImage: "line.3.horizontal.decrease") {
            model.isShowingFilter = true
        }
        .tint(model.filter.changeCount > 0 ? Color.accentColor : Color.primary)
        .badge(model.filter.changeCount)
    }

    private var addButton: some View {
        AddButton(label: "Add Expense", add: add).disabled(model.list == nil)
    }

    private var accountButton: some View {
        Button("Account", systemImage: "person") { model.isShowingAccount = true }
    }

    private func add() {
        model.form = model.newExpense()
    }

    private func undoDelete() {
        Task { await model.undoDelete() }
    }

    private func reload() {
        Task { await loadEverything() }
    }

    private func loadEverything() async {
        async let choices: Void = categories.load()
        await model.load()
        await choices
    }
}
