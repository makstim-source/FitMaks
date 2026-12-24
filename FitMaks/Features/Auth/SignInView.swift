import SwiftUI
import AuthenticationServices

struct SignInView: View {
    var onContinue: () -> Void

    @State private var animatePulse = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer()

                ZStack {
                    RoundedRectangle(cornerRadius: 36)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.appText.opacity(0.14),
                                    Color.appText.opacity(0.06),
                                    Color.appSurface
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 110, height: 110)
                        .rotationEffect(.degrees(animatePulse ? -3 : 3))
                        .shadow(color: themeShadowColor(), radius: 24)

                    Image(systemName: "sparkles")
                        .font(.system(size: 42, weight: .black))
                        .foregroundColor(.appText)
                        .scaleEffect(animatePulse ? 1.06 : 0.96)
                }

                VStack(spacing: 8) {
                    Text("ShapeForge")
                        .font(.system(size: 32, weight: .black))
                        .foregroundColor(.appText)
                        .tracking(1.2)

                    Text("Signing in is optional: your diary syncs\nthrough your own iCloud anyway")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.appMuted)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                }

                VStack(alignment: .leading, spacing: 12) {
                    featureRow(icon: "icloud.fill", text: "Your diary stays in your own iCloud")
                    featureRow(icon: "arrow.clockwise", text: "It all comes back after a reinstall")
                    featureRow(icon: "person.fill", text: "Apple ID adds only name and e-mail")
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.appSurface)
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.appBorder, lineWidth: 1))
                )
                .padding(.horizontal, 30)

                Spacer()

                VStack(spacing: 8) {
                    Button {
                        AuthService.shared.startSignIn {
                            onContinue()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "apple.logo")
                                .font(.system(size: 18, weight: .bold))
                            Text("Sign in with Apple")
                                .font(.system(size: 17, weight: .bold))
                        }
                        .foregroundColor(.appAccentText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Capsule().fill(Color.appText))
                    }

                    if let error = AuthService.shared.lastError {
                        Text(error)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.dataOver)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }
                }
                .padding(.horizontal, 30)

                Button("Continue without account") {
                    onContinue()
                }
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(.appMuted)
                .padding(.bottom, 20)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                animatePulse = true
            }
        }
    }

    private func featureRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.appText)
                .frame(width: 32, height: 32)
                .background(Circle().fill(Color.appText.opacity(0.10)))

            Text(text)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.appText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
