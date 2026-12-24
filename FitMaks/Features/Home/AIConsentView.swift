import SwiftUI

/// The question itself: what goes to the AI, where it goes and what stays. Shown before the first AI request
/// and opened again from App settings.
struct AIConsentCard: View {
    var isAllowed = false
    let onDecide: (Bool) -> Void

    static let privacyPolicy = URL(string: "https://aback-spot-4bb.notion.site/Privacy-Policy-for-ShapeForge-34bd5554b61f80a49697e680e256a038")!

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isAllowed ? "AI is on" : "Allow AI features?")
                    .font(.system(size: 26, weight: .black))
                    .foregroundColor(.appText)
                    .accessibilityAddTraits(.isHeader)

                Text("Scans, the AI Coach and the weekly analysis are done by Google Gemini, not on your phone. ShapeForge needs your permission to send it your data.")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.appMuted)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 14) {
                row(
                    icon: "camera.fill",
                    title: "What is sent",
                    text: "The photos and screenshots you scan and the text you type. The Coach and the analyses also get your meals, workouts, weigh-ins, goals, Fridge list and, if you signed in, your name."
                )
                row(
                    icon: "arrow.up.forward",
                    title: "Where it goes",
                    text: "To Google Gemini through the ShapeForge server, which passes it on and keeps no copy. Google handles it under its own terms."
                )
                row(
                    icon: "iphone",
                    title: "What stays",
                    text: "Your diary is kept on your devices and in your own iCloud. With AI off, it keeps working and nothing is sent to the AI."
                )
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color.appSurface)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.appBorder, lineWidth: 1))
            )

            VStack(spacing: 10) {
                Button { onDecide(true) } label: {
                    Text(isAllowed ? "Keep AI on" : "Allow")
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(.appOnSelected)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .selectionFill(true, cornerRadius: 16)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("aiConsentAllow")

                Button { onDecide(false) } label: {
                    Text(isAllowed ? "Turn AI off" : "Not now")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(.appText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .selectionFill(false, cornerRadius: 16)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("aiConsentDecline")
            }

            HStack(alignment: .firstTextBaseline) {
                Text("You can change this in App settings.")
                Spacer(minLength: 8)
                Link("Privacy Policy", destination: Self.privacyPolicy)
                    .underline()
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.appMuted)
        }
        .padding(22)
    }

    private func row(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.appText)
                .frame(width: 22, height: 20)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(.appText)
                Text(text)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.appMuted)
                    .lineSpacing(1)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The card over a dimmed screen, for the window that asks before the first request.
struct AIConsentPrompt: View {
    let onDecide: (Bool) -> Void

    @State private var isVisible = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(isVisible ? 0.6 : 0)
                .ignoresSafeArea()

            if isVisible {
                // small phones and large text: the card scrolls instead of losing its buttons
                ViewThatFits(in: .vertical) {
                    card
                    ScrollView(showsIndicators: false) { card }
                }
                .frame(maxWidth: 520)
                .background(
                    RoundedRectangle(cornerRadius: 32)
                        .fill(LinearGradient(
                            colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .overlay(RoundedRectangle(cornerRadius: 32).stroke(Color.appBorder, lineWidth: 1))
                )
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .onAppear {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.88)) { isVisible = true }
        }
        .accessibilityAddTraits(.isModal)
    }

    private var card: some View {
        AIConsentCard { allowed in
            withAnimation(.easeOut(duration: 0.2)) { isVisible = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onDecide(allowed) }
        }
    }
}
