import APIContract
import Domain

extension ExpenseCategory {
    init?(_ response: CategoryResponse) {
        guard let icon = Icon(rawValue: response.icon), let tint = Tint(rawValue: response.tint)
        else { return nil }
        try? self.init(id: response.id, name: response.name, icon: icon, tint: tint)
    }
}
