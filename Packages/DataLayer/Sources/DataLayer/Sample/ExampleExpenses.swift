import Domain
import Foundation

extension SampleStore {
    /// Two months of everyday expenses that end today.
    public static func example(today: CalendarDay) throws -> SampleStore {
        let coffee = try ExpenseCategory(id: UUID(), name: "Coffee", icon: .cup, tint: .brown)
        let pets = try ExpenseCategory(id: UUID(), name: "Pets", icon: .paw, tint: .purple)

        let expenses: [(daysAgo: Int, String, Int, ExpenseCategory, location: String, notes: String)] = [
            (58, "Electricity", 640_000, .utilities, "", ""),
            (55, "Weekly groceries", 720_000, .food, "Bến Thành Market", ""),
            (51, "Vet check-up", 450_000, pets, "", "Next vaccination in six months"),
            (47, "Train to Nha Trang", 890_000, .transportation, "Sài Gòn Station", ""),
            (46, "Seafood dinner", 1_150_000, .food, "Nha Trang", "Shared by three"),
            (42, "Birthday present", 500_000, .other, "", ""),
            (38, "Pharmacy", 135_000, .health, "", "Cough syrup"),
            (34, "Concert ticket", 800_000, .entertainment, "Opera House", ""),
            (30, "Rent", 6_500_000, .other, "", ""),
            (28, "Electricity", 585_000, .utilities, "", ""),
            (25, "Weekly groceries", 645_000, .food, "Bến Thành Market", ""),
            (21, "Cat food", 320_000, pets, "", "Two bags"),
            (18, "Dentist", 700_000, .health, "District 1", ""),
            (15, "Internet", 250_000, .utilities, "", ""),
            (12, "Fuel", 90_000, .transportation, "", ""),
            (9, "Weekly groceries", 580_000, .food, "Bến Thành Market", ""),
            (6, "Haircut", 150_000, .other, "", ""),
            (4, "Coffee with the team", 210_000, coffee, "Nguyễn Huệ Street", "Four people"),
            (3, "Airport taxi", 185_000, .transportation, "Tân Sơn Nhất Airport", ""),
            (2, "Movie night", 220_000, .entertainment, "", "Two tickets and popcorn"),
            (1, "Bánh mì", 35_000, .food, "", ""),
            (1, "Bus card", 100_000, .transportation, "", ""),
            (0, "Iced coffee", 45_000, coffee, "Nguyễn Huệ Street", ""),
            (0, "Lunch with Minh", 120_000, .food, "District 3", ""),
        ]

        return SampleStore(
            expenses: try expenses.map { daysAgo, title, amount, category, location, notes in
                try Expense(
                    id: UUID(), title: title, amount: Money(minorUnits: amount), category: category,
                    day: today.advanced(by: -daysAgo), location: location, notes: notes)
            },
            categories: [coffee, pets])
    }
}
