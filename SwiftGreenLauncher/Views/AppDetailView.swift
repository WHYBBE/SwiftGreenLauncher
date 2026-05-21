import SwiftUI

struct AppDetailView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    AppDetailIconView(app: app)
                        .frame(width: 80, height: 80)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.displayName)
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(app.identifier)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .textSelection(.enabled)

                        HStack(spacing: 12) {
                            Button(L10n.launch) { appStore.launchApp(app) }
                             Button(L10n.revealInFinder) { appStore.revealInFinder(app) }
                        }
                        .buttonStyle(.bordered)
                    }
                }

                Divider()

                infoRow(L10n.sortName, app.name)
                infoRow(L10n.displayName, app.displayName)
                infoRow("Bundle Identifier", app.identifier)
                infoRow(L10n.sortVersion, app.shortVersion)
                infoRow("Build", app.version)
                if let exec = app.executableName {
                    infoRow(L10n.executable, exec)
                }
                if let minVer = app.minimumSystemVersion {
                    infoRow(L10n.minSystemVer, minVer)
                }
                infoRow(L10n.sortSize, ByteCountFormatter.string(fromByteCount: app.fileSize, countStyle: .file))
                if let date = app.lastModified {
                    infoRow(L10n.lastModified, dateFormatter.string(from: date))
                }
                infoRow(L10n.path, app.bundlePath.path)
            }
            .padding(20)
        }
        .frame(width: 420, height: 480)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .frame(width: 120, alignment: .trailing)
                .foregroundColor(.secondary)
                .font(.callout)
            Text(value)
                .font(.callout)
                .textSelection(.enabled)
        }
    }
}

struct AppDetailIconView: View {
    let app: AppInfo
    @State private var iconImage: NSImage?

    var body: some View {
        Group {
            if let img = iconImage {
                Image(nsImage: img)
                    .resizable()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.accentColor.opacity(0.15))
                    .overlay {
                        Image(systemName: "app.dashed")
                            .font(.largeTitle)
                            .foregroundColor(.accentColor)
                    }
            }
        }
        .onAppear {
            DispatchQueue.global(qos: .userInitiated).async {
                var img: NSImage?
                if let iconURL = app.iconURL {
                    img = NSImage(contentsOf: iconURL)
                }
                if img == nil {
                    img = NSWorkspace.shared.icon(forFile: app.bundlePath.path)
                }
                if let img {
                    DispatchQueue.main.async { self.iconImage = img }
                }
            }
        }
    }
}
