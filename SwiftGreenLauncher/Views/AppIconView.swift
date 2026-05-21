import SwiftUI

struct AppIconView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @State private var iconImage: NSImage?
    @State private var showDetail = false
    @State private var isHovered = false
    @State private var showCategoryPicker = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                iconView
                    .frame(width: 64, height: 64)

                if appStore.appsNeedingUpdate.contains(where: { $0.id == app.id }) {
                    VStack {
                        HStack {
                            Spacer()
                            Circle()
                                .fill(Color.orange)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                        .font(.system(size: 8))
                                        .foregroundColor(.white)
                                )
                        }
                        Spacer()
                    }
                }
            }

            Text(app.displayName)
                .font(.caption)
                .lineLimit(2)
                .multilineTextAlignment(.center)

            Text(app.shortVersion)
                .font(.system(size: 9))
                .foregroundColor(.secondary)

            if !appStore.categoriesForApp(app).isEmpty {
                HStack(spacing: 3) {
                    ForEach(appStore.categoriesForApp(app)) { cat in
                        Circle()
                            .fill(Color(hex: cat.colorHex))
                            .frame(width: 6, height: 6)
                    }
                }
            }
        }
        .frame(width: 90)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.accentColor.opacity(0.05) : Color.clear)
        )
        .onHover { hovering in isHovered = hovering }
        .onAppear { loadIcon() }
        .onTapGesture(count: 2) {
            appStore.launchApp(app)
        }
        .onTapGesture(count: 1) {
            showCategoryPicker = true
        }
        .contextMenu {
            Button(L10n.launch) { appStore.launchApp(app) }
            Button(L10n.detail) { showDetail = true }
            Button(L10n.revealInFinder) { appStore.revealInFinder(app) }
            Divider()
            Button(L10n.setCategoryDots) { showCategoryPicker = true }
        }
        .popover(isPresented: $showDetail) {
            AppDetailView(app: app)
        }
        .popover(isPresented: $showCategoryPicker) {
            CategoryPickerView(app: app)
                .environmentObject(appStore)
        }
        .help(L10n.doubleClickLaunch)
    }

    @ViewBuilder
    private var iconView: some View {
        if let img = iconImage {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        } else {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.accentColor.opacity(0.15))
                .overlay {
                    Image(systemName: "app.dashed")
                        .font(.title2)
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
