import Domain
import SwiftUI

struct ExpenseListView: View {
    enum Placement {
        case wholeScreen, landscapePhone, besideDetail
    }

    let placement: Placement
    @Bindable var model: ExpensesModel
    let categories: CategoriesModel
    let load: () async -> Void
    let leaveSample: (() async -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 0) {
            if placement == .landscapePhone, let list = model.list {
                List { summary(of: list) }
                    .groupedStyle()
                    .containerRelativeFrame(.horizontal) { width, _ in width * 0.4 }
            }
            content
        }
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
        .navigationBarTitleDisplayMode(placement == .besideDetail ? .inline : .automatic)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { accountButton }
            ToolbarItemGroup(placement: .topBarTrailing) {
                filterButton
                addButton
            }
        }
    }

    @ViewBuilder private var content: some View {
        if let list = model.list {
            expenses(list)
        } else if let failure = model.failure {
            ScrollView {
                ContentUnavailableView {
                    Label("Can’t load your expenses", systemImage: failure.symbol)
                } description: {
                    Text(failure.message)
                } actions: {
                    Button("Try Again", action: reload).buttonStyle(.bordered)
                }
            }
            .defaultScrollAnchor(.center, for: .alignment)
            .scrollBounceBehavior(.basedOnSize)
        } else {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func expenses(_ list: ExpenseList) -> some View {
        ScrollViewReader { proxy in
            rows(of: list)
                .onChange(of: model.shownFilter) {
                    if let first = list.expenses.first { proxy.scrollTo(first.id, anchor: .bottom) }
                }
                .opacity(isWaiting ? 0.5 : 1)
                .animation(.default, value: isWaiting)
        }
    }

    private func rows(of list: ExpenseList) -> some View {
        List(selection: $model.openedID) {
            if let leaveSample {
                Section { SampleNotice(leave: leaveSample) }
            }
            if let failure = model.failure {
                Section {
                    RetryNotice(
                        failure: failure, detail: "Showing the last loaded list.",
                        retry: load)
                }
            } else if !categories.hasFailedDelete, let failure = categories.failure {
                Section {
                    RetryNotice(
                        failure: failure.error, detail: failure.detail, retry: categories.retry)
                }
            }
            if placement != .landscapePhone { summary(of: list) }
            if isEmpty(list), typeSize.isAccessibilitySize {
                emptyState.listRowBackground(Color.clear)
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
        .groupedStyle()
        .refreshable { await load() }
        .overlay {
            if isEmpty(list), !typeSize.isAccessibilitySize { emptyState }
        }
        .animation(.default, value: list)
    }

    @ViewBuilder private func summary(of list: ExpenseList) -> some View {
        if !list.expenses.isEmpty {
            Section { total(of: list) }
        }
        Section {
            CategoryChips(chosen: $model.filter.categories, categories: categories.all)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        }
    }

    private func row(_ expense: Expense, day: String? = nil) -> some View {
        NavigationLink(value: expense.id) { ExpenseRow(expense: expense, day: day) }
            .listRowBackground(model.openedID == expense.id ? OpenRowBackground() : nil)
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
        AdaptiveStack {
            Text(day.day.title(today: model.today)).frame(maxWidth: .infinity, alignment: .leading)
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
        AdaptiveStack {
            Text(model.shownFilter.order.title).frame(maxWidth: .infinity, alignment: .leading)
            Button("Reset") { model.filter.order = .newestFirst }
                .foregroundStyle(Color.accentColor)
        }
        .font(.subheadline.weight(.semibold))
        .textCase(nil)
    }

    private func isEmpty(_ list: ExpenseList) -> Bool {
        list.expenses.isEmpty && list.next == nil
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
        Group {
            if placement == .besideDetail {
                Button("Add Expense", systemImage: "plus", action: add)
            } else {
                AddButton(label: "Add Expense", add: add)
            }
        }
        .disabled(model.list == nil)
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
        Task { await load() }
    }
}

extension View {
    fileprivate func groupedStyle() -> some View {
        listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .listSectionSpacing(.compact)
    }
}

private struct OpenRowBackground: View {
    var body: some View {
        Color(.secondarySystemGroupedBackground).overlay(Color.accentColor.opacity(0.15))
    }
}
