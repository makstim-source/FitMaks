import SwiftUI
import SwiftData

/// One import in progress: the file picked in Settings or opened from another app.
struct DataImportRequest: Identifiable {
    let id = UUID()
    let url: URL
}

/// A data file opened from outside the app ("Open in ShapeForge") waits here until the home screen shows it.
@Observable
final class DataImportInbox {
    static let shared = DataImportInbox()
    var pending: DataImportRequest?
}

/// Shows what a data file would add or change, and loads it only after the person chooses how.
struct DataImportSheet: View {
    let request: DataImportRequest

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var plan: DataImporter.Plan?
    @State private var failure: String?
    @State private var outcome: DataImporter.Outcome?
    @State private var applySettings = false
    @State private var isWorking = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("Import Data")
                            .font(.system(size: 24, weight: .black))
                            .foregroundColor(.appText)
                        Spacer()
                        Button("Close") { dismiss() }
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundColor(.appMuted)
                            .accessibilityIdentifier("importCloseButton")
                    }

                    if let outcome {
                        doneCard(outcome)
                    } else if let failure {
                        messageCard(icon: "exclamationmark.triangle.fill", tint: .dataOver, text: failure)
                    } else if let plan {
                        planCard(plan)
                        actions(plan)
                    } else {
                        HStack(spacing: 10) {
                            ProgressView().tint(.appText)
                            Text("Reading the file…")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.appMuted)
                        }
                        .padding(.vertical, 30)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .task { await load() }
    }

    // MARK: - Pieces

    private func planCard(_ plan: DataImporter.Plan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let exported = plan.file.exportedAt {
                Text("File from \(exported.formatted(date: .abbreviated, time: .shortened))\(plan.file.appVersion.map { " · ShapeForge \($0)" } ?? "")")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.appMuted)
            }

            ForEach(plan.kinds) { kind in
                let count = plan.counts[kind] ?? DataImporter.Count()
                HStack(alignment: .firstTextBaseline) {
                    Text(kind.title)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(.appText)
                    Spacer()
                    Text(summary(count))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(count.new + count.changed > 0 ? .appText : .appMuted)
                        .multilineTextAlignment(.trailing)
                }
                .accessibilityElement(children: .combine)
            }

            if plan.hasSettings {
                Toggle(isOn: $applySettings) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Profile and goals")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(.appText)
                        Text("Replace age, weight, goal and targets with the file's")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.appMuted)
                    }
                }
                .tint(.appSelected)
            }

            Text("Nothing is deleted. Photos are not part of the file: what is already here keeps its photo, new records come without one.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.appMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(card)
    }

    @ViewBuilder
    private func actions(_ plan: DataImporter.Plan) -> some View {
        let new = plan.totalNew
        let changed = plan.totalChanged

        if new == 0 && changed == 0 && !applySettings {
            messageCard(icon: "checkmark.circle.fill", tint: .dataSteps, text: "Everything in this file is already here.")
        }

        if new > 0 || (changed == 0 && applySettings) {
            Button { run(plan, updateExisting: false) } label: {
                Text(new > 0 ? "Add \(new) new" : "Apply profile and goals")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.appOnSelected)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .selectionFill(true, cornerRadius: 16)
            }
            .buttonStyle(.plain)
            .disabled(isWorking)
            .accessibilityIdentifier("importAddNewButton")
        }

        if changed > 0 {
            Button { run(plan, updateExisting: true) } label: {
                VStack(spacing: 3) {
                    Text(new > 0 ? "Add new and update \(changed) changed" : "Update \(changed) changed")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(.appText)
                    Text("Records already here take the file's values")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.appMuted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .selectionFill(false, cornerRadius: 16)
            }
            .buttonStyle(.plain)
            .disabled(isWorking)
            .accessibilityIdentifier("importUpdateButton")
        }
    }

    private func doneCard(_ outcome: DataImporter.Outcome) -> some View {
        var parts: [String] = []
        if outcome.added > 0 { parts.append("added \(outcome.added)") }
        if outcome.updated > 0 { parts.append("updated \(outcome.updated)") }
        if outcome.settingsApplied { parts.append("profile and goals replaced") }
        let text = parts.isEmpty ? "Nothing needed changing." : "Done: " + parts.joined(separator: ", ") + "."
        return VStack(spacing: 14) {
            messageCard(icon: "checkmark.circle.fill", tint: .dataSteps, text: text)
            Button { dismiss() } label: {
                Text("Done")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.appOnSelected)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .selectionFill(true, cornerRadius: 16)
            }
            .buttonStyle(.plain)
        }
    }

    private func messageCard(icon: String, tint: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)
            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(card)
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.appSurface)
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.appBorder, lineWidth: 1))
    }

    private func summary(_ count: DataImporter.Count) -> String {
        var parts: [String] = []
        if count.new > 0 { parts.append("\(count.new) new") }
        if count.changed > 0 { parts.append("\(count.changed) changed") }
        if count.same > 0 { parts.append("\(count.same) already here") }
        if count.unreadable > 0 { parts.append("\(count.unreadable) unreadable") }
        return parts.isEmpty ? "empty" : parts.joined(separator: " · ")
    }

    // MARK: - Work

    private func load() async {
        guard plan == nil, failure == nil else { return }
        let url = request.url
        do {
            let file = try await Task.detached(priority: .userInitiated) {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url, options: .mappedIfSafe)
                return try DataImporter.decode(data)
            }.value
            plan = try DataImporter.plan(for: file, context: modelContext)
        } catch {
            failure = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        // a file handed over by another app is a copy in the app's Inbox: it is not needed once read
        if url.path.contains("/Inbox/") {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func run(_ plan: DataImporter.Plan, updateExisting: Bool) {
        isWorking = true
        do {
            outcome = try DataImporter.apply(plan, context: modelContext, updateExisting: updateExisting, applySettings: applySettings)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            failure = "Could not save: \(error.localizedDescription)"
        }
        isWorking = false
    }
}
