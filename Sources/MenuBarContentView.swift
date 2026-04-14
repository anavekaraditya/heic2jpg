import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            heroCard

            if appModel.status == .permissionNeeded {
                onboardingPanel
            }

            compactStatRow

            VStack(spacing: 10) {
                folderRow(
                    title: "Source",
                    subtitle: appModel.watchedFolderDisplayName,
                    path: appModel.watchedFolderPath,
                    symbol: "square.and.arrow.down",
                    actionTitle: "Change",
                    action: appModel.chooseWatchedFolder
                )

                folderRow(
                    title: "Output",
                    subtitle: appModel.outputFolderDisplayName,
                    path: appModel.outputFolderPath,
                    symbol: "photo.badge.checkmark",
                    actionTitle: "Change",
                    action: appModel.chooseOutputFolder
                )
            }

            if let lastConvertedFileName = appModel.lastConvertedFileName {
                surfacePanel {
                    HStack(spacing: 12) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Latest Export")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(lastConvertedFileName)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                }
            }

            if let lastErrorMessage = appModel.lastErrorMessage, appModel.status == .failed {
                surfacePanel {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(.orange)
                        Text(lastErrorMessage)
                            .font(.footnote)
                            .foregroundStyle(.primary)
                    }
                }
            }

            footerPanel
        }
        .padding(14)
        .frame(width: 390)
        .background(panelBackground)
    }

    private var heroCard: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.ultraThinMaterial.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Dropline")
                            .font(.system(size: 19, weight: .semibold))
                        Text(appModel.statusTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(statusAccent)
                    }
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 36, height: 36)
                        Image("MenuBarIcon")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .foregroundStyle(statusAccent)
                    }
                }

                Text(appModel.statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    capsuleLabel("Auto Convert", symbol: "bolt")
                    capsuleLabel("Private", symbol: "lock")
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
    }

    private var onboardingPanel: some View {
        surfacePanel {
            VStack(alignment: .leading, spacing: 8) {
                Label("On-device only", systemImage: "lock")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Choose the folders you want Dropline to access. Nothing leaves this Mac.")
                    .font(.footnote)
                Text(appModel.setupNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var compactStatRow: some View {
        surfacePanel {
            HStack {
                Label("\(appModel.processedCount) processed", systemImage: "checklist")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Label(appModel.outputFolderDisplayName, systemImage: "photo.badge.checkmark")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private var footerPanel: some View {
        surfacePanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Button("Reset Access") {
                        appModel.resetFolderAccess()
                    }
                    .buttonStyle(.bordered)

                    Button("Show Output") {
                        appModel.revealOutputFolder()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!appModel.canStartWatching)

                    Spacer(minLength: 0)

                    Button("Quit") {
                        NSApp.terminate(nil)
                    }
                    .buttonStyle(.borderedProminent)
                }

                HStack {
                    Text(appModel.versionDescription)
                    Spacer()
                    Text("Local only")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func folderRow(
        title: String,
        subtitle: String,
        path: String,
        symbol: String,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        surfacePanel {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(subtitle)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                    Text(path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                    Button(actionTitle, action: action)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
    }

    private func surfacePanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
            )
    }

    private func capsuleLabel(_ title: String, symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.ultraThinMaterial.opacity(0.45), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
    }

    private var statusAccent: Color {
        switch appModel.status {
        case .watching:
            return .accentColor
        case .converting:
            return .orange
        case .failed:
            return .red
        case .idle, .permissionNeeded:
            return .secondary
        }
    }

    private var panelBackground: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(.ultraThinMaterial.opacity(0.35))
    }
}
