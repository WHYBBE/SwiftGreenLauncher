import SwiftUI

struct AppIconView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @State private var iconImage: NSImage?
    @State private var showDetail = false
    @State private var isHovered = false
    @State private var showCategoryPicker = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 6) {
                iconView
                    .frame(width: 64, height: 64)

                Text(app.displayName)
                    .font(.caption)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.center)

                Text(app.shortVersion)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)

                HStack(spacing: 3) {
                    if appStore.categoriesForApp(app).isEmpty {
                        Color.clear.frame(width: 6, height: 6)
                    } else {
                        ForEach(appStore.categoriesForApp(app)) { cat in
                            Circle()
                                .fill(Color(hex: cat.colorHex))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
                .frame(height: 6)
            }
        }
        .frame(width: 90)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.accentColor.opacity(0.05) : Color.clear)
        )
        .onHover { hovering in
            isHovered = hovering
            appStore.hoveredApp = hovering ? app : nil
        }
        .help(app.displayName)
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
