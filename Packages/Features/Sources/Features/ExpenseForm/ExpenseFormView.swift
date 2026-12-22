import Domain
import SwiftUI

struct ExpenseFormView: View {
    enum Field {
        case amount, title, location, notes
    }

    private static let failureID = "failure"

    @Bindable var model: ExpenseFormModel
    let categories: CategoriesModel
    let onSave: (Expense) -> Void
    @FocusState private var focus: Field?
    @State private var isPickingDay = false
    @State private var isDiscarding = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var height
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                amountLayout {
                    if !typeSize.isAccessibilitySize {
                        amountField
                            .padding(.horizontal)
                            .containerRelativeFrame(.horizontal) { width, _ in
                                isLandscapePhone ? width * 0.4 : width
                            }
                    }
                    Form {
                        if let failure = model.failure {
                            Section {
                                FailureBanner(message: "\(failure.message) Your changes are still here.") {
                                    Button("Try Again", action: save)
                                }
                                .listRowInsets(EdgeInsets())
                                .id(Self.failureID)
                            }
                        }
                        if typeSize.isAccessibilitySize {
                            Section { amountField.id(Field.amount) }
                        }
                        Section {
                            textRow("Title", problem: model.problems.title, field: .title) {
                                TextField("Title", text: $model.draft.title, prompt: Text("Required"))
                            }
                            categoryRow
                            dayRow
                            locationRow
                            notesRow.id(Field.notes)
                        }
                    }
                }
                .background(Color(.systemGroupedBackground))
                .onChange(of: model.draft.notes) {
                    if focus == .notes { scroll.scrollTo(Field.notes, anchor: .bottom) }
                }
                .onChange(of: model.problems) { _, problems in
                    if let field = problems.firstField { scroll.scrollTo(field) }
                }
                .onChange(of: model.failure) { _, failure in
                    if failure != nil { withAnimation { scroll.scrollTo(Self.failureID, anchor: .top) } }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .disabled(model.isSaving)
            .navigationTitle(model.isEditing ? "Edit Expense" : "New Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if model.hasChanges { isDiscarding = true } else { dismiss() }
                    }
                    .disabled(model.isSaving)
                    .confirmationDialog(discardQuestion, isPresented: $isDiscarding) {
                        Button(discardAnswer, role: .destructive) { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    SaveButton(isSaving: model.isSaving, save: save)
                }
            }
        }
        .interactiveDismissDisabled(model.hasChanges)
        .onAppear {
            if !model.isEditing { focus = .amount }
        }
    }

    private var amountField: some View {
        AmountField(amount: $model.draft.amount, problem: model.problems.amount)
            .focused($focus, equals: .amount)
    }

    private var isLandscapePhone: Bool { height == .compact }

    private var amountLayout: AnyLayout {
        isLandscapePhone ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
    }

    private var discardQuestion: LocalizedStringKey {
        model.isEditing ? "Discard your changes?" : "Discard this expense?"
    }

    private var discardAnswer: LocalizedStringKey {
        model.isEditing ? "Discard Changes" : "Discard Expense"
    }

    private var categoryRow: some View {
        NavigationLink {
            CategoryPicker(selection: $model.draft.category, model: categories)
        } label: {
            LabeledContent("Category") {
                HStack(spacing: 6) {
                    Image(systemName: model.draft.category.icon.symbol)
                        .foregroundStyle(model.draft.category.tint.color)
                        .accessibilityHidden(true)
                    Text(model.draft.category.name)
                }
            }
        }
    }

    @ViewBuilder private var dayRow: some View {
        Button {
            focus = nil
            withAnimation { isPickingDay.toggle() }
        } label: {
            LabeledContent("Date") {
                Text(model.draft.day.title(today: model.today)).foregroundStyle(Color.secondary)
            }
            .foregroundStyle(Color.primary)
        }
        if isPickingDay {
            DatePicker(
                "Date", selection: $model.draft.date, in: ...model.latestDay.noon(in: .current),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
        }
    }

    private var locationRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                textRow("Location", problem: model.problems.location, field: .location) {
                    TextField("Location", text: $model.draft.location, prompt: Text("Type a place"))
                }
                Button {
                    Task { await model.findPlace() }
                } label: {
                    Image(systemName: "location")
                        .opacity(model.isFindingPlace ? 0 : 1)
                        .overlay { if model.isFindingPlace { ProgressView() } }
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .disabled(model.isFindingPlace)
                .accessibilityLabel("Use Current Location")
                .padding(.vertical, -12)
            }
            if let failure = model.placeFailure { PlaceFailureNote(failure: failure) }
        }
    }

    // Long text loses its first lines when a multi-line field sits beside a label.
    private var notesRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(
                "Notes", text: $model.draft.notes, prompt: Text("Notes (optional)"), axis: .vertical
            )
            .lineLimit(1...5)
            .accessibilityLabel("Notes")
            .focused($focus, equals: .notes)
            if let problem = model.problems.notes { ProblemLabel(problem) }
        }
    }

    private func textRow(
        _ label: LocalizedStringKey, problem: LocalizedStringKey?, field: Field,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            AdaptiveStack(alignment: .firstTextBaseline) {
                Text(label).accessibilityHidden(true)
                content()
                    .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                    .accessibilityLabel(label)
                    .focused($focus, equals: field)
            }
            if let problem { ProblemLabel(problem) }
        }
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .contentShape(.rect)
        .onTapGesture { focus = field }
        .id(field)
    }

    private func save() {
        Task {
            if let expense = await model.save() {
                onSave(expense)
                dismiss()
            } else if let field = model.problems.firstField {
                focus = field
            }
        }
    }
}

extension ExpenseDraft {
    fileprivate var date: Date {
        get { day.noon(in: .current) }
        set { day = CalendarDay(newValue, in: .current) }
    }
}

extension ExpenseProblems {
    fileprivate var firstField: ExpenseFormView.Field? {
        if amount != nil { return .amount }
        if title != nil { return .title }
        if location != nil { return .location }
        return notes == nil ? nil : .notes
    }

    fileprivate var amount: LocalizedStringKey? {
        if contains(.amountMissing) { return "Enter an amount above 0" }
        return contains(.amountTooLarge) ? "Enter a smaller amount" : nil
    }

    fileprivate var title: LocalizedStringKey? {
        if contains(.titleMissing) { return "Add a title" }
        return contains(.titleTooLong) ? "Use at most \(Expense.maximumTitleLength) characters" : nil
    }

    fileprivate var location: LocalizedStringKey? {
        contains(.locationTooLong) ? "Use at most \(Expense.maximumLocationLength) characters" : nil
    }

    fileprivate var notes: LocalizedStringKey? {
        contains(.notesTooLong) ? "Use at most \(Expense.maximumNotesLength) characters" : nil
    }
}
