import SwiftUI

struct AccountView: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        List {
            Section("Аккаунт") {
                if let account = auth.account {
                    LabeledContent(
                        "Email",
                        value: auth.isMockMode ? "Локальный режим" : (account.email ?? "Гость")
                    )
                }
            }

            if auth.isMockMode {
                Section {
                    Text("Supabase не настроен, данные хранятся в памяти до перезапуска.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else {
                Section {
                    Button("Выйти", role: .destructive) {
                        Task { await auth.signOut() }
                    }
                    .disabled(auth.isBusy)
                }
            }
        }
        .navigationTitle("Профиль")
    }
}
