import SwiftUI
import UIKit

/// The person's permission to send something to the AI. Every AI request goes through `GeminiService.sendToGemini`,
/// which asks here first, so nothing leaves the phone for the AI before a clear "Allow".
///
/// After "Not now" the next thing the person starts themselves (a scan, a question to the coach) asks again;
/// analyses that start on their own check `isDeclined` and stay quiet.
@MainActor @Observable
final class AIConsent {
    static let shared = AIConsent()

    enum Decision: String {
        case allowed, declined
    }

    nonisolated static let decisionKey = "aiDataConsent"
    nonisolated static let dateKey = "aiDataConsentDate"
    nonisolated static let declinedMessage = "Nothing was sent: AI is off. You can allow it in Profile → App settings → AI and your data."

    private(set) var decision: Decision?
    private(set) var decidedAt: Date?
    var isAllowed: Bool { decision == .allowed }
    var isDeclined: Bool { decision == .declined }

    @ObservationIgnored private let defaults: UserDefaults
    /// puts the question on the screen; false when there is no screen to put it on
    @ObservationIgnored private let ask: @MainActor (AIConsent) -> Bool
    @ObservationIgnored private var waiting: [CheckedContinuation<Bool, Never>] = []

    init(defaults: UserDefaults = .standard, ask: @escaping @MainActor (AIConsent) -> Bool = { AIConsentWindow.show(for: $0) }) {
        self.defaults = defaults
        self.ask = ask
        decision = Self.stored(in: defaults)
        decidedAt = defaults.object(forKey: Self.dateKey) as? Date
    }

    /// Readable from any thread, for the moment a request is about to go out.
    nonisolated static func stored(in defaults: UserDefaults = .standard) -> Decision? {
        defaults.string(forKey: decisionKey).flatMap(Decision.init(rawValue:))
    }

    /// Whether the request may go out; asks the person when they have not allowed it yet. Requests that arrive
    /// while the question is on the screen wait for the same answer.
    func request() async -> Bool {
        if isAllowed { return true }
        return await withCheckedContinuation { continuation in
            waiting.append(continuation)
            if waiting.count == 1, !ask(self) {
                answerWaiting(false)
            }
        }
    }

    func decide(_ allowed: Bool, now: Date = Date()) {
        let decision: Decision = allowed ? .allowed : .declined
        self.decision = decision
        decidedAt = now
        defaults.set(decision.rawValue, forKey: Self.decisionKey)
        defaults.set(now, forKey: Self.dateKey)
        answerWaiting(allowed)
    }

    /// As if the person had never been asked: part of deleting all data.
    func forget() {
        decision = nil
        decidedAt = nil
        defaults.removeObject(forKey: Self.decisionKey)
        defaults.removeObject(forKey: Self.dateKey)
        answerWaiting(false)
    }

    private func answerWaiting(_ allowed: Bool) {
        let requests = waiting
        waiting = []
        requests.forEach { $0.resume(returning: allowed) }
    }

    nonisolated static func alertTitle(for message: String?) -> String {
        message == declinedMessage ? "AI is off" : "AI Error"
    }
}

/// The question sits in a window of its own above everything: a request can start on the home screen, in My Food,
/// in the coach or in a report, and a sheet could only come up over one of them.
@MainActor
enum AIConsentWindow {
    private static var window: UIWindow?
    private static weak var previousKeyWindow: UIWindow?

    static func show(for consent: AIConsent) -> Bool {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first(where: { $0.activationState == .foregroundInactive })
        else { return false }

        let host = UIHostingController(rootView: AIConsentPrompt { allowed in
            hide()
            consent.decide(allowed)
        })
        host.view.backgroundColor = .clear

        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.overrideUserInterfaceStyle = AppTheme.current.palette.preferredScheme == .light ? .light : .dark
        window.rootViewController = host
        previousKeyWindow = scene.keyWindow
        window.makeKeyAndVisible()
        self.window = window
        return true
    }

    private static func hide() {
        window?.isHidden = true
        window = nil
        previousKeyWindow?.makeKey()
    }
}
