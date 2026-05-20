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
                        Text("可更新")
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
                showCategoryPicker = true
            } label: {
                Image(systemName: "tag")
            }
            .buttonStyle(.borderless)
            .help("设置分类")

            Button {
                appStore.launchApp(app)
            } label: {
                Image(systemName: "play.fill")
            }
            .buttonStyle(.borderless)
            .help("启动应用")

            Button {
                showDetail = true
            } label: {
                Image(systemName: "info.circle")
            }
            .buttonStyle(.borderless)
            .help("详细信息")

            Button {
                appStore.revealInFinder(app)
            } label: {
                Image(systemName: "folder")
            }
            .buttonStyle(.borderless)
            .help("在 Finder 中显示")

            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("从目录中移除")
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
