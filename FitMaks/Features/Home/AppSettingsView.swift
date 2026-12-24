import SwiftUI
import StoreKit
import SwiftData
import UniformTypeIdentifiers

struct ExportedDataFile: Identifiable {
    let url: URL
    var id: String { url.path }
}

struct AppSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var isShowingThemeSelection = false
    @State private var isShowingPaywall = false
    @State private var isShowingSignOutConfirm = false
    @State private var isShowingDeleteData = false
    @State private var isShowingAIConsent = false
    @State private var isExporting = false
    @State private var exportedFile: ExportedDataFile?
    @State private var exportError: String?
    @State private var isPickingImportFile = false
    @State private var importRequest: DataImportRequest?

    private var appVersionLabel: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    private var selectedThemeName: String {
        AppTheme.current.palette.name
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.appBackgroundStart,
                        Color.appBackgroundMid,
                        Color.appBackgroundEnd
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        subscriptionCard
                        if AppTheme.areAlternateThemesEnabled {
                            themeCard
                        }
                        accountCard
                        aiCard
                        dataCard
                        supportCard
                    }
                    .padding()
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("App Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.appText)
                    .bold()
                }
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .fullScreenCover(isPresented: $isShowingThemeSelection) {
            ThemeSelectionView(isFirstRun: false) {
                isShowingThemeSelection = false
            }
        }
        .sheet(isPresented: $isShowingPaywall) {
            PaywallView()
        }
        .sheet(item: $exportedFile) { file in
            ShareFileSheet(url: file.url)
                .presentationDetents([.medium, .large])
        }
        .fileImporter(isPresented: $isPickingImportFile, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            // the file picker is still closing: the import sheet comes up right after it
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                importRequest = DataImportRequest(url: url)
            }
        }
        .sheet(item: $importRequest) { request in
            DataImportSheet(request: request)
                .presentationDetents([.large])
        }
        .alert("Sign Out", isPresented: $isShowingSignOutConfirm) {
            Button("Sign Out", role: .destructive) {
                AuthService.shared.signOut()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your diary stays on this device and keeps syncing through your own iCloud. Only the link to your Apple ID is removed.")
        }
        .sheet(isPresented: $isShowingAIConsent) {
            aiConsentSheet
        }
        .sheet(isPresented: $isShowingDeleteData) {
            DeleteDataSheet(isSignedIn: AuthService.shared.isSignedIn) {
                isShowingDeleteData = false
                DataEraser.shared.begin()
            }
            .presentationDetents([.large])
        }
    }

    private var subscriptionCard: some View {
        let sub = SubscriptionManager.shared

        return VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: sub.isPro ? "crown.fill" : "lock.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(sub.isPro ? .appText : .appMuted)

                        Text(sub.isPro ? "ShapeForge Pro" : "Free Plan")
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(.appText)
                    }

                    if sub.isPro {
                        Text(sub.hasPermanentAccess ? "Yours forever, no subscription needed" : "All features unlocked")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.appMuted)
                    } else {
                        Text("\(AIUsageLimiter.scansRemaining) AI scans left today")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.appMuted)
                    }
                }

                Spacer()

                if !sub.isPro {
                    Button {
                        isShowingPaywall = true
                    } label: {
                        Text("Upgrade")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(.appAccentText)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(themePrimaryButtonGradient()))
                            .shadow(color: themeShadowColor(), radius: 10, y: 5)
                    }
                    .buttonStyle(.plain)
                }
            }

            if sub.hasSubscription {
                Button {
                    Task {
                        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                            try? await AppStore.showManageSubscriptions(in: windowScene)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "creditcard")
                            .font(.system(size: 13, weight: .bold))
                        Text("Manage Subscription")
                            .font(.system(size: 13, weight: .heavy))
                    }
                    .foregroundColor(.appMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.appSurface))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else if !sub.isPro {
                Button {
                    Task { await sub.restorePurchases() }
                } label: {
                    Text("Restore Purchases")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(.appMuted)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(themeCardGradient())
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
        )
    }

    private var themeCard: some View {
        Button {
            isShowingThemeSelection = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.appText.opacity(0.10))

                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.appText)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Theme")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(.appText)

                    Text(selectedThemeName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.appMuted)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.appMuted)
            }
            .padding(16)
            .background(cardBackground)
        }
        .buttonStyle(.plain)
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(AuthService.shared.isSignedIn ? Color.appText.opacity(0.10) : Color.appSurface)

                    Image(systemName: AuthService.shared.isSignedIn ? "person.crop.circle.badge.checkmark" : "person.crop.circle.badge.xmark")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(AuthService.shared.isSignedIn ? .appText : .appMuted)
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    if AuthService.shared.isSignedIn {
                        Text(AuthService.shared.displayName ?? "Apple ID connected")
                            .font(.headline)
                            .fontWeight(.heavy)
                            .foregroundColor(.appText)

                        Text(AuthService.shared.email ?? "Signed in with Apple")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.appMuted)
                    } else {
                        Text("Not signed in")
                            .font(.headline)
                            .fontWeight(.heavy)
                            .foregroundColor(.appText)

                        Text("Your diary syncs through your own iCloud anyway")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.appMuted)
                    }
                }

                Spacer()
            }

            if AuthService.shared.isSignedIn {
                Button {
                    isShowingSignOutConfirm = true
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 14, weight: .bold))
                        Text("Sign Out")
                            .font(.subheadline)
                            .fontWeight(.heavy)
                    }
                    .foregroundColor(.appMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.appSurface))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                deleteButton("Delete Account and Data")
            } else {
                Button {
                    AuthService.shared.startSignIn()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 16, weight: .bold))
                        Text("Sign in with Apple")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.appAccentText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.appText))
                }
                .buttonStyle(.plain)

                if let error = AuthService.shared.lastError {
                    Text(error)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.dataOver)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.appMuted)

                Text("Your Data")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.appText)
            }

            Text("One file with your diary, workouts, weigh-ins, steps, daily goals, Fridge, Meals and shopping list. Photos are not included. The same file can be loaded back: it adds what is missing and never deletes.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.appMuted)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                exportData()
            } label: {
                HStack(spacing: 8) {
                    if isExporting {
                        ProgressView()
                            .tint(.appText)
                    } else {
                        Image(systemName: "doc.badge.arrow.up")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text(isExporting ? "Preparing…" : "Export My Data")
                        .font(.subheadline)
                        .fontWeight(.heavy)
                }
                .foregroundColor(.appText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.appSurface))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(isExporting)
            .accessibilityIdentifier("exportDataButton")

            Button {
                isPickingImportFile = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 14, weight: .bold))
                    Text("Import Data")
                        .font(.subheadline)
                        .fontWeight(.heavy)
                }
                .foregroundColor(.appText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.appSurface))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("importDataButton")

            if let exportError {
                Text(exportError)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.dataOver)
            }

            // signed in, the same button sits with the account
            if !AuthService.shared.isSignedIn {
                deleteButton("Delete All Data")
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func deleteButton(_ title: String) -> some View {
        Button {
            isShowingDeleteData = true
        } label: {
            HStack {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.heavy)
            }
            .foregroundColor(.dataOver)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.dataOver.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dataOver.opacity(0.18), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("deleteDataButton")
    }

    // MARK: - AI and the data it gets

    private var aiStatus: String {
        let consent = AIConsent.shared
        guard let decision = consent.decision else { return "Not allowed yet: ShapeForge asks before the first scan" }
        let day = consent.decidedAt.map { " since \($0.formatted(date: .abbreviated, time: .omitted))" } ?? ""
        return decision == .allowed ? "On\(day). See what is sent" : "Off\(day). Nothing is sent"
    }

    private var aiCard: some View {
        Button {
            isShowingAIConsent = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.appText.opacity(0.10))

                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.appText)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 4) {
                    Text("AI and your data")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(.appText)

                    Text(aiStatus)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.appMuted)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.appMuted)
            }
            .padding(16)
            .background(cardBackground)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("aiConsentRow")
    }

    private var aiConsentSheet: some View {
        ZStack {
            LinearGradient(
                colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                AIConsentCard(isAllowed: AIConsent.shared.isAllowed) { allowed in
                    AIConsent.shared.decide(allowed)
                    isShowingAIConsent = false
                }
                .padding(.top, 10)
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func exportData() {
        isExporting = true
        exportError = nil
        Task {
            do {
                exportedFile = ExportedDataFile(url: try await DataExporter.makeFile(context: modelContext))
            } catch {
                exportError = "Could not prepare the file: \(error.localizedDescription)"
            }
            isExporting = false
        }
    }

    private var supportCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.appMuted)

                Text("Support & Legal")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.appText)
            }

            HStack(spacing: 8) {
                Image(systemName: "number")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.appMuted)

                Text(appVersionLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.appMuted)
            }

            Link(destination: AIConsentCard.privacyPolicy) {
                settingsLinkRow(title: "Privacy Policy", icon: "hand.raised.fill")
            }

            Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                settingsLinkRow(title: "Terms of Use", icon: "doc.text.fill")
            }

            Link(destination: URL(string: "mailto:m@makstim.fi")!) {
                settingsLinkRow(title: "Contact Support", icon: "envelope.fill")
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func settingsLinkRow(title: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.appMuted)
                .frame(width: 20)

            Text(title)
                .font(.system(size: 14, weight: .heavy))
                .foregroundColor(.appText)

            Spacer()

            Image(systemName: "arrow.up.right")
                .font(.caption.bold())
                .foregroundColor(.appMuted)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.appSurface))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.appBorder, lineWidth: 1))
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.appSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
    }
}
