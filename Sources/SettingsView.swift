import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appModel: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                settingsHero

                card(title: "Locations", subtitle: "Choose where images arrive and where finished JPEGs are saved.") {
                    VStack(spacing: 14) {
                        if appModel.status == .permissionNeeded {
                            infoRow(
                                title: "Private setup",
                                message: "Dropline only accesses the folders you choose, and every conversion stays on this Mac."
                            )
                        }

                        settingsFolderRow(
                            title: "Source",
                            value: appModel.watchedFolderDisplayName,
                            path: appModel.watchedFolderPath,
                            symbol: "square.and.arrow.down",
                            tint: .accentColor,
                            buttonTitle: "Change",
                            action: appModel.chooseWatchedFolder
                        )

                        settingsFolderRow(
                            title: "Output",
                            value: appModel.outputFolderDisplayName,
                            path: appModel.outputFolderPath,
                            symbol: "photo.badge.checkmark",
                            tint: .secondary,
                            buttonTitle: "Change",
                            action: appModel.chooseOutputFolder
                        )
                    }
                }

                card(title: "Output", subtitle: "Refine image quality and how much of the original library should be touched.") {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Image quality")
                                    .font(.headline)
                                Spacer()
                                Text("\(Int(appModel.settings.jpegQuality * 100))%")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }

                            Slider(
                                value: Binding(
                                    get: { appModel.settings.jpegQuality },
                                    set: { appModel.setJPEGQuality($0) }
                                ),
                                in: 0.5...1.0
                            )

                            Text("Higher values keep more detail. Lower values make lighter, upload-friendly files.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        premiumToggle(
                            title: "Keep original HEIC files",
                            subtitle: "Leave the source image in place after the JPEG is created.",
                            isOn: Binding(
                                get: { appModel.settings.preserveOriginals },
                                set: { appModel.setPreserveOriginals($0) }
                            )
                        )

                        premiumToggle(
                            title: "Scan existing files on launch",
                            subtitle: "Look through the source folder at launch and finish any older HEIC files still waiting there.",
                            isOn: Binding(
                                get: { appModel.settings.convertExistingFilesOnLaunch },
                                set: { appModel.setConvertExistingFilesOnLaunch($0) }
                            )
                        )
                    }
                }

                card(title: "General", subtitle: "Simple repair tools and build details for beta sharing.") {
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Processing history")
                                    .font(.headline)
                                Text("Clear the local index if you want older files to be treated as new again.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Clear") {
                                appModel.clearHistory()
                            }
                            .buttonStyle(.bordered)
                        }

                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Folder access")
                                    .font(.headline)
                                Text("Clear saved folder permissions if a shared beta build needs to be set up again.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Reset Access") {
                                appModel.resetFolderAccess()
                            }
                            .buttonStyle(.bordered)
                        }

                        infoRow(
                            title: appModel.versionDescription,
                            message: "Direct-download beta. Local only, no uploads, no analytics."
                        )
                    }
                }
            }
            .padding(18)
        }
        .background(settingsBackground)
    }

    private var settingsHero: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image("MenuBarIcon")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(.primary)
                    Text("Dropline")
                        .font(.system(size: 25, weight: .semibold))
                }
                Text("A quiet Mac utility that turns incoming HEIC photos into clean, share-ready JPEGs.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    settingsBadge("Auto Convert", symbol: "bolt")
                    settingsBadge("Private", symbol: "lock")
                }
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity)
    }

    private func card<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.5), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 1)
        )
    }

    private func settingsFolderRow(
        title: String,
        value: String,
        path: String,
        symbol: String,
        tint: Color,
        buttonTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(tint.opacity(0.08))
                    .frame(width: 44, height: 44)
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline.weight(.semibold))
                Text(path)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Button(buttonTitle, action: action)
                .buttonStyle(.bordered)
        }
        .padding(12)
        .background(.ultraThinMaterial.opacity(0.4), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func infoRow(title: String, message: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.4), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func premiumToggle(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
        }
        .padding(12)
        .background(.ultraThinMaterial.opacity(0.4), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func settingsBadge(_ title: String, symbol: String) -> some View {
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

    private var settingsBackground: some View {
        RoundedRectangle(cornerRadius: 0, style: .continuous)
            .fill(.ultraThinMaterial.opacity(0.2))
            .ignoresSafeArea()
    }
}
