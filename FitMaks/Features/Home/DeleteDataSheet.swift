import SwiftUI
import SwiftData

/// Says exactly what "delete" takes away, offers a copy first and waits for the word DELETE.
struct DeleteDataSheet: View {
    let isSignedIn: Bool
    let onConfirm: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var summary: DataEraser.Summary?
    @State private var confirmation = ""
    @State private var isExporting = false
    @State private var exportedFile: ExportedDataFile?
    @State private var exportError: String?
    @FocusState private var isTyping: Bool

    static let word = "DELETE"

    private var isConfirmed: Bool {
        confirmation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == Self.word
    }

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
                        Text("Delete All Data")
                            .font(.system(size: 24, weight: .black))
                            .foregroundColor(.appText)
                        Spacer()
                        Button("Cancel") { dismiss() }
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundColor(.appMuted)
                            .accessibilityIdentifier("deleteCancelButton")
                    }

                    listCard
                    copyCard
                    confirmCard
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(AppTheme.current.palette.preferredScheme)
        .onAppear { summary = try? DataEraser.summary(context: modelContext) }
        .sheet(item: $exportedFile) { file in
            ShareFileSheet(url: file.url)
                .presentationDetents([.medium, .large])
        }
    }

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("This cannot be undone", systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .heavy))
                .foregroundColor(.dataOver)

            if let summary, summary.total > 0 {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(summary.lines, id: \.self) { line in
                        HStack(spacing: 9) {
                            Circle().fill(Color.appMuted).frame(width: 5, height: 5)
                            Text(line)
                                .font(.system(size: 15, weight: .heavy))
                                .foregroundColor(.appText)
                        }
                    }
                }
                .accessibilityIdentifier("deleteSummary")
            }

            Text("Also your photos, profile, goals, streaks and achievements\(isSignedIn ? ", your name and e-mail, and the link to your Apple ID" : "").")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.appText)
                .fixedSize(horizontal: false, vertical: true)

            Text("It goes from this device and from iCloud, so your other devices with the same iCloud lose the diary too. Steps and weight in Apple Health stay. A subscription is not cancelled by this: you manage it in the App Store.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.appMuted)
                .lineSpacing(1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(card)
    }

    private var copyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Keep a copy first?")
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.appText)

            Text("The file holds everything except photos and can be loaded back later.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.appMuted)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: exportCopy) {
                HStack(spacing: 8) {
                    if isExporting {
                        ProgressView().tint(.appText)
                    } else {
                        Image(systemName: "doc.badge.arrow.up")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text(isExporting ? "Preparing…" : "Export My Data")
                        .font(.system(size: 15, weight: .heavy))
                }
                .foregroundColor(.appText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .selectionFill(false, cornerRadius: 16)
            }
            .buttonStyle(.plain)
            .disabled(isExporting)

            if let exportError {
                Text(exportError)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.dataOver)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(card)
    }

    private var confirmCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Type \(Self.word) to confirm")
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.appText)

            TextField(Self.word, text: $confirmation)
                .font(.system(size: 17, weight: .heavy))
                .foregroundColor(.appText)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($isTyping)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.appElevated))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appBorder, lineWidth: 1))
                .accessibilityIdentifier("deleteConfirmField")

            Button {
                isTyping = false
                onConfirm()
            } label: {
                Text("Delete everything")
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(isConfirmed ? .white : .appMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(isConfirmed ? Color.dataOver : Color.appSurface)
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isConfirmed ? Color.clear : Color.appBorder, lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isConfirmed)
            .accessibilityIdentifier("deleteEverythingButton")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(card)
    }

    private var card: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.appSurface)
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.appBorder, lineWidth: 1))
    }

    private func exportCopy() {
        isTyping = false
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
}

/// Stands in for the whole app while the data is being deleted.
struct ErasingDataView: View {
    @Environment(\.modelContext) private var modelContext
    private var eraser: DataEraser { DataEraser.shared }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [.appBackgroundStart, .appBackgroundMid, .appBackgroundEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                if let failure = eraser.failure {
                    Text(failure)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.appText)
                        .multilineTextAlignment(.center)

                    Button("Back to the diary") { eraser.giveUp() }
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.appText)
                } else {
                    ProgressView().tint(.appText)
                    Text("Deleting your data…")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundColor(.appText)
                }
            }
            .padding(30)
        }
        .task { await eraser.eraseAll(container: modelContext.container) }
    }
}
