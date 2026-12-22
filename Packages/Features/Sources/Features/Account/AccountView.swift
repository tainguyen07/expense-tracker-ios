import Domain
import SwiftUI

struct AccountView: View {
    let account: Account
    let signOut: () async -> Void
    @State private var isSigningOut = false
    @ScaledMetric private var pictureSize = 48
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section { signedIn }
                Section {
                    Button(role: .destructive, action: leave) {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(Color(.failure))
                    }
                    .disabled(isSigningOut)
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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

    private var signedIn: some View {
        HStack(spacing: 14) {
            Image(systemName: "person")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: pictureSize, height: pictureSize)
                .background(Color.accentColor.opacity(0.14), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text("Signed in as")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(verbatim: account.email.rawValue)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func leave() {
        isSigningOut = true
        Task { await signOut() }
    }
}
