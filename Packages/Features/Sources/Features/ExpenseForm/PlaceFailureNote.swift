import Domain
import SwiftUI

struct PlaceFailureNote: View {
    let failure: PlaceError

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(message).foregroundStyle(Color.secondary)
            if failure == .notAllowed, let settings = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: settings)
                    .buttonStyle(.borderless)
                    .foregroundStyle(Color.accentColor)
                    .fontWeight(.semibold)
            }
        }
        .font(.footnote)
        .onAppear { AccessibilityNotification.Announcement(String(localized: message)).post() }
    }

    private var message: LocalizedStringResource {
        switch failure {
        case .notAllowed: "Location access is off. Type a place, or turn it on in Settings."
        case .notFound: "Can’t find where you are. Try again, or type a place."
        }
    }
}

#Preview {
    Form {
        PlaceFailureNote(failure: .notAllowed)
        PlaceFailureNote(failure: .notFound)
    }
}
