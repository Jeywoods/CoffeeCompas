import SwiftUI

struct AuthView: View {
    @Environment(AuthStore.self) private var auth

    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.brown)
                Text("Coffee Compass")
                    .font(.largeTitle.bold())
                Text(isSignUp ? "Создайте аккаунт" : "Войдите в аккаунт")
                    .foregroundStyle(.secondary)

                Picker("Режим", selection: $isSignUp) {
                    Text("Вход").tag(false)
                    Text("Регистрация").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: isSignUp) { _, _ in auth.clearError() }

                VStack(alignment: .leading, spacing: 12) {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    if !email.trimmed.isEmpty && !emailIsValid {
                        Text("Введите корректный email")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    SecureField("Пароль", text: $password)
                        .textContentType(isSignUp ? .newPassword : .password)
                        .padding()
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    if !password.isEmpty && password.count < 6 {
                        Text("Пароль должен быть не короче 6 символов")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                if let error = auth.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Button {
                    Task {
                        if isSignUp {
                            await auth.signUp(email: email, password: password)
                        } else {
                            await auth.signIn(email: email, password: password)
                        }
                    }
                } label: {
                    HStack {
                        if auth.isBusy {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSignUp ? "Зарегистрироваться" : "Войти")
                            .bold()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.brown, in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
                }
                .disabled(!isFormValid || auth.isBusy)

                Button("Продолжить как гость") {
                    Task { await auth.continueAsGuest() }
                }
                .disabled(auth.isBusy)
            }
            .padding(24)
        }
    }

    private var emailIsValid: Bool {
        let value = email.trimmed
        let parts = value.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2,
              !parts[0].isEmpty,
              !value.contains(where: { $0.isWhitespace }) else {
            return false
        }
        let domain = parts[1]
        return domain.contains(".")
            && !domain.hasPrefix(".")
            && !domain.hasSuffix(".")
            && !domain.contains("..")
    }

    private var isFormValid: Bool {
        emailIsValid && password.count >= 6
    }
}
