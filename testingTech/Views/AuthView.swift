import SwiftUI

struct AuthView: View {
    @Environment(AuthService.self) private var authService
    @State private var displayName = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 40) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 64))
                    .foregroundStyle(Color.appPrimary)

                Text("NearBy")
                    .font(.largeTitle.bold())

                Text("Temukan orang di sekitarmu\nyang open to connect")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 16) {
                TextField("Nama kamu", text: $displayName)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.name)
                    .focused($isFocused)
                    .submitLabel(.go)
                    .onSubmit { trySignIn() }
                    .padding(.horizontal, 32)

                Button(action: trySignIn) {
                    Text("Mulai")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(displayName.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? Color.appSecondary.opacity(0.3)
                                    : Color.appPrimary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(displayName.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(.horizontal, 32)
            }

            Spacer().frame(height: 40)
        }
        .onAppear { isFocused = true }
    }

    private func trySignIn() {
        guard !displayName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        authService.signIn(displayName: displayName)
    }
}

#Preview {
    AuthView()
        .environment(AuthService())
}
