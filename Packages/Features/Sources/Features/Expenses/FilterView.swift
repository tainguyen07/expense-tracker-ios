import Domain
import SwiftUI

struct FilterView: View {
    @Bindable var model: ExpensesModel
    let categories: CategoriesModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Sort by") {
                    Picker("Sort by", selection: $model.filter.order) {
                        ForEach(ExpenseOrder.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Date") { period }
                Section("Category") {
                    if !categories.hasFailedDelete, let failure = categories.failure {
                        RetryNotice(
                            failure: failure.error, detail: failure.detail, retry: categories.retry)
                    }
                    FlowLayout {
                        ForEach(categories.all) { category in
                            Chip(
                                title: category.name,
                                isChosen: model.filter.categories.contains(category.id)
                            ) {
                                model.filter.toggle(category.id)
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .safeAreaInset(edge: .bottom) { showButton.dynamicTypeSize(...DynamicTypeSize.accessibility1) }
            .navigationTitle("Filter & Sort")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") { model.filter = ExpenseFilter() }
                        .disabled(model.filter == ExpenseFilter())
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Done").fontWeight(.semibold).foregroundStyle(Color(.onAccent))
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                }
            }
        }
    }

    @ViewBuilder private var period: some View {
        Picker("Date", selection: $model.filter.period) {
            Text("All").tag(ExpenseFilter.Period.all)
            Text("Week").tag(ExpenseFilter.Period.week)
            Text("Month").tag(ExpenseFilter.Period.month)
            Text("Custom").tag(ExpenseFilter.Period.custom(customDays))
        }
        .pickerStyle(.segmented)
        if case .custom(let days) = model.filter.period {
            DatePicker(
                "From", selection: date(days.lowerBound) { days.starting(on: $0) },
                displayedComponents: .date)
            DatePicker(
                "To", selection: date(days.upperBound) { days.ending(on: $0) },
                displayedComponents: .date)
        }
    }

    private var customDays: ClosedRange<CalendarDay> {
        model.filter.query(today: model.today).days ?? model.today...model.today
    }

    private func date(
        _ day: CalendarDay, change: @escaping (CalendarDay) -> ClosedRange<CalendarDay>
    ) -> Binding<Date> {
        Binding {
            day.noon(in: .current)
        } set: {
            model.filter.period = .custom(change(CalendarDay($0, in: .current)))
        }
    }

    private var showButton: some View {
        Button {
            dismiss()
        } label: {
            showTitle
                .fontWeight(.semibold)
                .foregroundStyle(Color(.onAccent))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding()
    }

    private var showTitle: Text {
        guard let list = model.list, !model.isOutdated else { return Text("Show Expenses") }
        return Text("Show ^[\(list.count) Expense](inflect: true)")
    }
}
