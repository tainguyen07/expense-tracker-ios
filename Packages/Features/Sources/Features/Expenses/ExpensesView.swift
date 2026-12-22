import Domain
import SwiftUI

struct ExpensesView: View {
    @State private var model: ExpensesModel
    @State private var categories: CategoriesModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.verticalSizeClass) private var height
    @Environment(\.dynamicTypeSize) private var typeSize

    private let account: Account?
    private let leave: () async -> Void

    init(
        account: Account?, repositories: Repositories, places: any PlaceFinder,
        leave: @escaping () async -> Void
    ) {
        self.account = account
        self.leave = leave
        _model = State(
            initialValue: ExpensesModel(expenses: repositories.expenses, places: places) {
                CalendarDay(.now, in: .current)
            })
        _categories = State(initialValue: CategoriesModel(categories: repositories.categories))
    }

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            ExpenseListView(
                placement: placement, model: model, categories: categories, load: load,
                leaveSample: account == nil ? leave : nil
            )
            .navigationSplitViewColumnWidth(min: 340, ideal: 380, max: 420)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            if let expense = model.opened {
                ExpenseDetailView(model: model, expense: expense).id(expense.id)
            } else {
                placeholder
            }
        }
        .navigationSplitViewStyle(.balanced)
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await load()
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
            AccountView(account: account, categories: categories, leave: leave)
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

    private var placement: ExpenseListView.Placement {
        if width == .regular { return .besideDetail }
        return height == .compact && !typeSize.isAccessibilitySize ? .landscapePhone : .wholeScreen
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

    private var placeholder: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()
            if model.list?.expenses.isEmpty == false {
                ContentUnavailableView(
                    "No expense selected", systemImage: "doc.text",
                    description: Text("Choose one from the list to see it here."))
            }
        }
    }

    private func reload() {
        Task { await load() }
    }

    private func load() async {
        async let choices: Void = categories.load()
        await model.load()
        await choices
    }
}
