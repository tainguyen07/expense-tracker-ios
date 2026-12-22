import Domain
import SwiftUI

struct CategoryFormView: View {
    private static let unscaledIconSize: CGFloat = 44
    private static let failureID = "failure"

    @Bindable var model: CategoryFormModel
    let onSave: (ExpenseCategory) -> Void
    @FocusState private var isNaming: Bool
    @State private var isDiscarding = false
    @ScaledMetric private var iconSize = Self.unscaledIconSize
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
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
                    Section {
                        preview.listRowBackground(Color.clear)
                    }
                    Section {
                        name
                    } footer: {
                        Text("Each name can be used once.")
                    }
                    Section("Icon") { icons }
                    Section("Colour") { tints }
                }
                .onChange(of: model.failure) { _, failure in
                    if failure != nil { withAnimation { scroll.scrollTo(Self.failureID, anchor: .top) } }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, 8, for: .scrollContent)
            .scrollDismissesKeyboard(.interactively)
            .disabled(model.isSaving)
            .navigationTitle(model.isEditing ? "Edit Category" : "New Category")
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
        .interactiveDismissDisabled(model.isSaving || model.hasChanges)
        // The field cannot take the focus until the form is enabled again.
        .onChange(of: model.isSaving) { _, isSaving in
            if !isSaving, model.nameProblem != nil { isNaming = true }
        }
        .onAppear {
            if !model.isEditing { isNaming = true }
        }
    }

    private var discardQuestion: LocalizedStringKey {
        model.isEditing ? "Discard your changes?" : "Discard this category?"
    }

    private var discardAnswer: LocalizedStringKey {
        model.isEditing ? "Discard Changes" : "Discard Category"
    }

    private var preview: some View {
        CategoryIcon(icon: model.icon, tint: model.tint, size: 80)
            .frame(maxWidth: .infinity)
    }

    private var name: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField("Name", text: $model.name, prompt: Text("Name"))
                .focused($isNaming)
                .submitLabel(.done)
            if let problem = model.nameProblem { ProblemLabel(problem.message) }
        }
    }

    private var icons: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: iconSize))], spacing: 8) {
            ForEach(ExpenseCategory.Icon.allCases, id: \.self) { icon in
                let isChosen = icon == model.icon
                Button {
                    model.icon = icon
                } label: {
                    CategoryIcon(
                        icon: icon, tint: isChosen ? model.tint : .gray, size: Self.unscaledIconSize
                    )
                    .overlay {
                        if isChosen {
                            RoundedRectangle(cornerRadius: iconSize / 3.6)
                                .strokeBorder(model.tint.color, lineWidth: 2)
                        }
                    }
                }
                .accessibilityLabel(icon.label)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 4)
    }

    private var tints: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: iconSize))], spacing: 8) {
            ForEach(ExpenseCategory.Tint.choices, id: \.self) { tint in
                let isChosen = tint == model.tint
                Button {
                    model.tint = tint
                } label: {
                    Circle()
                        .fill(tint.color)
                        .frame(width: iconSize, height: iconSize)
                        .overlay {
                            if isChosen {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color(.systemBackground))
                            }
                        }
                }
                .accessibilityLabel(tint.label)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 4)
    }

    private func save() {
        Task {
            if let category = await model.save() {
                onSave(category)
                dismiss()
            } else if model.nameProblem != nil {
                isNaming = true
            }
        }
    }
}

extension CategoryFormModel.NameProblem {
    fileprivate var message: LocalizedStringKey {
        switch self {
        case .missing: "Add a name"
        case .tooLong: "Use at most \(ExpenseCategory.maximumNameLength) characters"
        case .taken: "You already have a category with this name"
        }
    }
}

extension ExpenseCategory.Icon {
    fileprivate var label: LocalizedStringKey {
        switch self {
        case .cup: "Cup"
        case .paw: "Paw"
        case .forkAndKnife: "Fork and knife"
        case .car: "Car"
        case .film: "Film"
        case .bolt: "Bolt"
        case .cross: "Cross"
        case .tag: "Tag"
        case .receipt: "Receipt"
        case .wallet: "Wallet"
        case .location: "Location"
        case .grid: "Grid"
        }
    }
}

extension ExpenseCategory.Tint {
    fileprivate static let choices: [Self] = [.brown, .orange, .green, .blue, .purple, .pink]

    fileprivate var label: LocalizedStringKey {
        switch self {
        case .brown: "Brown"
        case .orange: "Orange"
        case .green: "Green"
        case .blue: "Blue"
        case .purple: "Purple"
        case .pink: "Pink"
        case .gray: "Grey"
        }
    }
}
