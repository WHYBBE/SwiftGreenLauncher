import SwiftUI

struct AppGridView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @State private var iconImage: NSImage?
    @State private var showDetail = false
    @State private var showDeleteConfirm = false
    @State private var isHovered = false
    @State private var showCategoryPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                iconView
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(app.displayName)
                            .font(.callout)
                            .fontWeight(.medium)
                            .lineLimit(1)

                        if appStore.appsNeedingUpdate.contains(where: { $0.id == app.id }) {
                            Circle()
                                .fill(Color.orange)
                                .frame(width: 8, height: 8)
                        }
                    }
                    Text(app.shortVersion)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    if !appStore.categoriesForApp(app).isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(appStore.categoriesForApp(app)) { cat in
                                    HStack(spacing: 2) {
                                        Circle()
                                            .fill(Color(hex: cat.colorHex))
                                            .frame(width: 6, height: 6)
                                        Text(cat.name)
                                            .font(.system(size: 9))
                                    }
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(Color(hex: cat.colorHex).opacity(0.12)))
                                    .foregroundColor(Color(hex: cat.colorHex))
                                }
                            }
                        }
                    }
                }

                Spacer()
            }

            HStack(spacing: 4) {
                if app.fileSize > 0 {
                    Label(
                        ByteCountFormatter.string(fromByteCount: app.fileSize, countStyle: .file),
                        systemImage: "internaldrive"
                    )
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }

                if let minVer = app.minimumSystemVersion {
                    Label(minVer, systemImage: "desktopcomputer")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    appStore.launchApp(app)
                } label: {
                    Image(systemName: "play.fill")
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .help(L10n.launchApp)

                Button {
                    showCategoryPicker = true
                } label: {
                    Image(systemName: "tag")
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .help(L10n.setCategory)

                Button {
                    showDetail = true
                } label: {
                    Image(systemName: "info.circle")
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .help(L10n.detailInfo)

                Button {
                    appStore.revealInFinder(app)
                } label: {
                    Image(systemName: "folder")
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .help(L10n.revealInFinder)

                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .help(L10n.removeFromDir)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovered ? Color.accentColor.opacity(0.05) : Color(nsColor: .controlBackgroundColor))
        )
        .onHover { hovering in isHovered = hovering }
        .onAppear { loadIcon() }
        .popover(isPresented: $showDetail) {
            AppDetailView(app: app)
        }
        .popover(isPresented: $showCategoryPicker) {
            CategoryPickerView(app: app)
                .environmentObject(appStore)
        }
        .alert(L10n.confirmDelete, isPresented: $showDeleteConfirm) {
            Button(L10n.cancel, role: .cancel) {}
            Button(L10n.delete, role: .destructive) {
                appStore.deleteApp(app)
            }
        } message: {
            Text(L10n.deleteMessage(app.displayName))
        }
    }

    @ViewBuilder
    private var iconView: some View {
        if let img = iconImage {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 9))
        } else {
            RoundedRectangle(cornerRadius: 9)
                .fill(Color.accentColor.opacity(0.15))
                .overlay {
                    Image(systemName: "app.dashed")
                    .font(.body)
                    .foregroundColor(.accentColor)
                }
        }
    }

    private func loadIcon() {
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
