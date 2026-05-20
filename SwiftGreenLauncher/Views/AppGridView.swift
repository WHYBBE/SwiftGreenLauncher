import SwiftUI

struct AppGridView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @State private var iconImage: NSImage?
    @State private var showDetail = false
    @State private var showDeleteConfirm = false
    @State private var isHovered = false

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

                if isHovered {
                    Button {
                        appStore.launchApp(app)
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)

                    Button {
                        showDetail = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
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
        .alert("确认删除", isPresented: $showDeleteConfirm) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                appStore.deleteApp(app)
            }
        } message: {
            Text("确定要从管理目录中删除 \"\(app.displayName)\" 吗？此操作不可撤销。")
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
