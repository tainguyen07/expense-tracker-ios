import Domain
import SwiftUI

struct AccountView: View {
    let account: Account?
    let categories: CategoriesModel
    let leave: () async -> Void
    @State private var isLeaving = false
    @ScaledMetric private var pictureSize = 48
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if categories.hasFailedDelete, let failure = categories.failure {
                    Section {
                        RetryNotice(
                            failure: failure.error, detail: failure.detail, retry: categories.retry)
                    }
                }
                Section {
                    if let account { signedIn(as: account) } else { exploring }
                }
                Section {
                    NavigationLink {
                        CategoriesView(model: categories)
                    } label: {
                        Label("Categories", systemImage: "tag")
                    }
                }
                Section {
                    leaveButton.disabled(isLeaving)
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
                    .disabled(categories.isDeleting)
                }
            }
        }
        .interactiveDismissDisabled(categories.isDeleting)
    }

    private func signedIn(as account: Account) -> some View {
        row(symbol: "person") {
            Text("Signed in as")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(verbatim: account.email.rawValue)
        }
    }

    private var exploring: some View {
        row(symbol: "sparkles.rectangle.stack") {
            Text("Sample data")
            Text("Changes here are not kept.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func row(symbol: String, @ViewBuilder text: () -> some View) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: pictureSize, height: pictureSize)
                .background(Color.accentColor.opacity(0.14), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, content: text)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var leaveButton: some View {
        if account == nil {
            Button(action: startLeaving) {
                Label("Create an Account", systemImage: "person.badge.plus")
            }
        } else {
            Button(role: .destructive, action: startLeaving) {
                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    .foregroundStyle(Color(.failure))
            }
        }
    }

    private func startLeaving() {
        isLeaving = true
        Task { await leave() }
    }
}
