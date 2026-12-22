import SwiftUI

struct TypingIndicatorView: View {
    var color: Color
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .frame(width: 8, height: 8)
                .offset(y: isAnimating ? -3 : 3)
                .animation(.easeInOut(duration: 0.4).repeatForever().delay(0.0), value: isAnimating)

            Circle()
                .frame(width: 8, height: 8)
                .offset(y: isAnimating ? -3 : 3)
                .animation(.easeInOut(duration: 0.4).repeatForever().delay(0.2), value: isAnimating)

            Circle()
                .frame(width: 8, height: 8)
                .offset(y: isAnimating ? -3 : 3)
                .animation(.easeInOut(duration: 0.4).repeatForever().delay(0.4), value: isAnimating)
        }
        .foregroundColor(color)
        .frame(height: 20)
        .onAppear { isAnimating = true }
    }
}

struct TypewriterText: View {
    var text: String
    var isEnabled: Bool
    var speed: UInt64 = 14_000_000

    @State private var displayedText = ""
    @State private var hasAnimated = false

    var body: some View {
        Text(renderedText)
            .onAppear(perform: startIfNeeded)
            .onChange(of: text) { _, _ in
                displayedText = ""
                hasAnimated = false
                startIfNeeded()
            }
    }

    private var renderedText: String {
        guard isEnabled else {
            return text
        }

        return displayedText + (displayedText.count < text.count ? "▌" : "")
    }

    private func startIfNeeded() {
        guard isEnabled else {
            displayedText = text
            return
        }

        guard !hasAnimated else {
            return
        }

        hasAnimated = true
        displayedText = ""

        Task {
            for character in text {
                try? await Task.sleep(nanoseconds: speed)
                await MainActor.run {
                    displayedText.append(character)
                }
            }
        }
    }
}

struct CoachMessageBubble: View {
    var message: ChatMessage
    /// No longer paints the chat: the AI is a feature, not data, so its bubbles and avatar stay neutral in every
    /// theme (colour means data). Kept so existing call sites still compile.
    var accentColor: Color = .appText
    var assistantName: String = "ShapeForge Coach"

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if message.isUser {
                Spacer(minLength: 38)
            } else {
                assistantAvatar
            }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 7) {
                Text(message.isUser ? "You" : assistantName)
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.appMuted)
                    .tracking(0.6)

                if let image = message.attachedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 128, height: 128)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.appBorder, lineWidth: 1)
                        )
                }

                if !message.text.isEmpty {
                    TypewriterText(text: message.text, isEnabled: !message.isUser && message.shouldTypewrite)
                        .font(.system(size: 15, weight: .medium))
                        .lineSpacing(3)
                        .foregroundColor(.appText)
                        .multilineTextAlignment(message.isUser ? .trailing : .leading)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .frame(maxWidth: 292, alignment: message.isUser ? .trailing : .leading)
            .background(bubbleBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(message.isUser ? Color.appText.opacity(0.22) : Color.appBorder, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .shadow(color: shadowColor, radius: message.isUser ? 10 : 14, x: 0, y: 6)

            if !message.isUser {
                Spacer(minLength: 38)
            }
        }
    }

    private var assistantAvatar: some View {
        let pastel = isPastelDayTheme()

        return ZStack {
            Group {
                if pastel {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.98), Color.appText.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.appText.opacity(0.14), lineWidth: 1)
                        )
                } else {
                    Circle()
                        .fill(Color.appText.opacity(0.12))
                        .overlay(Circle().stroke(Color.appBorder, lineWidth: 1))
                }
            }

            Image(systemName: "sparkles")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(.appText)
        }
        .frame(width: 32, height: 32)
        .shadow(color: themeShadowColor().opacity(pastel ? 0.5 : 0.65), radius: pastel ? 6 : 10)
    }

    private var bubbleBackground: some View {
        let pastel = isPastelDayTheme()

        return RoundedRectangle(cornerRadius: 22)
            .fill(
                LinearGradient(
                    colors: message.isUser
                        ? (pastel
                            ? [Color.appText.opacity(0.08), Color.white.opacity(0.97), Color.appElevated]
                            : [Color.appText.opacity(0.14), Color.appText.opacity(0.08), Color.appElevated])
                        : (pastel
                            ? [Color.white.opacity(0.98), Color.appSurface, Color.appElevated]
                            : [Color.appSurface, Color.appElevated, Color.appSurface.opacity(0.78)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }

    private var shadowColor: Color {
        themeShadowColor().opacity(message.isUser ? 0.4 : 0.65)
    }
}

struct CoachTypingBubble: View {
    /// No longer paints the indicator (the AI chat is neutral, colour means data). Kept so call sites compile.
    var accentColor: Color = .appText

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.appText.opacity(0.10))
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.appText)
            }
            .frame(width: 32, height: 32)

            TypingIndicatorView(color: .appMuted)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(themeCardGradient())
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color.appBorder, lineWidth: 1)
                        )
                )
                .shadow(color: themeShadowColor().opacity(0.42), radius: 8, x: 0, y: 4)

            Spacer()
        }
    }
}

struct SwipeToDeleteModifier: ViewModifier {
    var action: () -> Void
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        ZStack(alignment: .trailing) {
            ZStack(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 15).fill(Color.dataOver)
                Image(systemName: "trash")
                    .font(.title3)
                    .foregroundColor(.appText)
                    .padding(.trailing, 20)
            }
            // shown only while the row is pulled aside; at rest its edge used to bleed red around the row's corners
            .opacity(offset < 0 ? 1 : 0)
            .onTapGesture {
                withAnimation(.spring()) {
                    offset = 0
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    action()
                }
            }

            content
                // Forge diary rows sit on one flat plate, so the cover under a row matches that plate
                .background(AppTheme.current.isForge ? ForgeHeat.plate : Color.appBackgroundMid)
                .cornerRadius(15)
                .offset(x: offset)
                .gesture(
                    DragGesture(minimumDistance: 30)
                        .onChanged { value in
                            guard abs(value.translation.width) > abs(value.translation.height) else {
                                return
                            }

                            if value.translation.width < 0 {
                                offset = max(value.translation.width, -80)
                            } else if offset < 0 && value.translation.width > 0 {
                                offset = min(value.translation.width - 80, 0)
                            }
                        }
                        .onEnded { value in
                            withAnimation(.spring()) {
                                offset = value.translation.width < -40 ? -80 : 0
                            }
                        }
                )
        }
    }
}

extension View {
    func swipeToDelete(action: @escaping () -> Void) -> some View {
        modifier(SwipeToDeleteModifier(action: action))
    }
}

extension DateFormatter {
    static let yyyyMMdd: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()

    static let yyyyMM: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }()
}

/// A delete button that asks first. The trash icon sits right next to other buttons, and a slip of the finger
/// must not cost a meal with its photo.
struct ConfirmedDeleteButton<Label: View>: View {
    let question: String
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    @State private var isAsking = false

    var body: some View {
        Button { isAsking = true } label: { label() }
            .accessibilityLabel("Delete")
            .accessibilityIdentifier("deleteEntryButton")
            .confirmationDialog(question, isPresented: $isAsking, titleVisibility: .visible) {
                Button("Delete", role: .destructive, action: action)
                Button("Cancel", role: .cancel) {}
            }
    }
}
