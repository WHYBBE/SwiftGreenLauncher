import SwiftUI

struct AppCardView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @State private var iconImage: NSImage?
    @State private var showDetail = false
    @State private var showDeleteConfirm = false
    @State private var showCategoryPicker = false

    var body: some View {
        HStack(spacing: 12) {
            iconView
                .frame(width: 48, height: 48)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(app.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    if appStore.appsNeedingUpdate.contains(where: { $0.id == app.id }) {
                        Text(L10n.updatable)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.orange.opacity(0.2)))
                            .foregroundColor(.orange)
                    }
                }

                HStack(spacing: 8) {
                    Label(app.shortVersion, systemImage: "number")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if let minVer = app.minimumSystemVersion {
                        Label(minVer, systemImage: "desktopcomputer")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                HStack(spacing: 4) {
                    Text(app.identifier)
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.6))
                        .lineLimit(1)

                    if !appStore.categoriesForApp(app).isEmpty {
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

            Spacer()

            sizeView

            Button {
                appStore.launchApp(app)
            } label: {
                Label(L10n.launch, systemImage: "play.fill")
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.accentColor.opacity(0.15)))
            }
            .buttonStyle(.plain)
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
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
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
                .clipShape(RoundedRectangle(cornerRadius: 10))
        } else {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.accentColor.opacity(0.15))
                .overlay {
                    Image(systemName: "app.dashed")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                }
        }
    }

    @ViewBuilder
    private var sizeView: some View {
        if app.fileSize > 0 {
            Text(ByteCountFormatter.string(fromByteCount: app.fileSize, countStyle: .file))
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)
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
                DispatchQueue.main.async {
                    self.iconImage = img
                }
            }
        }
    }
}
