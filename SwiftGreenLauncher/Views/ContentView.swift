import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appStore: AppStore
    @State private var dragOver = false
    @State private var showGroupedByCategory = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            VStack(spacing: 0) {
                toolbar
                mainContent
            }
        }
        .sheet(isPresented: $appStore.showImportSheet) {
            ImportView()
                .environmentObject(appStore)
        }
        .onDrop(of: [.fileURL], isTargeted: $dragOver) { providers in
            handleDrop(providers)
        }
        .overlay {
            if dragOver && appStore.appDirectory != nil {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [10]))
                    .foregroundColor(.accentColor)
                    .padding(8)
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.accentColor)
                            Text("拖入 .app 文件以导入")
                                .font(.headline)
                                .foregroundColor(.accentColor)
                        }
                    }
            }
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(selection: $appStore.selectedCategory) {
                Section("分类") {
                    Label("全部应用", systemImage: "app.dashed")
                        .tag(SidebarSelection.all)

                    ForEach(appStore.categories.filter { !$0.isCollapsed }) { cat in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: cat.colorHex))
                                .frame(width: 10, height: 10)
                            Text(cat.name)
                        }
                        .tag(SidebarSelection.category(cat.id))
                    }
                }
            }
            .listStyle(.sidebar)

            HStack {
                Spacer()

                Button {
                    openSettings()
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help("分类设置")
            }
            .padding(10)
        }
        .frame(minWidth: 160)
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            TextField("搜索应用...", text: $appStore.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 180)

            sortMenu

            Spacer()

            if appStore.isScanning {
                ProgressView()
                    .controlSize(.small)
                Text("扫描中...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("\(appStore.filteredApps.count) 个应用")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Toggle(isOn: $showGroupedByCategory) {
                Image(systemName: "rectangle.split.1x2")
            }
            .toggleStyle(.button)
            .help("按分类分组显示")

            viewModePicker

            Button {
                importFromFilePicker()
            } label: {
                Image(systemName: "square.and.arrow.down")
            }
            .buttonStyle(.borderless)
            .help("导入应用")
            .disabled(appStore.appDirectory == nil)

            Button {
                withAnimation { appStore.scanForApps() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("重新扫描")

            Button {
                chooseDirectory()
            } label: {
                Image(systemName: "folder.badge.plus")
            }
            .buttonStyle(.borderless)
            .help("选择应用目录")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var sortMenu: some View {
        Menu {
            ForEach(SortField.allCases, id: \.self) { field in
                Button {
                    if appStore.sortField == field {
                        appStore.sortAscending.toggle()
                    } else {
                        appStore.sortField = field
                        appStore.sortAscending = true
                    }
                } label: {
                    HStack {
                        Text(field.label)
                        if appStore.sortField == field {
                            Image(systemName: appStore.sortAscending ? "chevron.up" : "chevron.down")
                        }
                    }
                }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .help("排序方式")
    }

    private var viewModePicker: some View {
        Picker("", selection: $appStore.viewMode) {
            ForEach(ViewMode.allCases, id: \.self) { mode in
                Image(systemName: mode.icon)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .frame(width: 120)
        .help("切换视图")
    }

    @ViewBuilder
    private var mainContent: some View {
        if appStore.appDirectory == nil {
            emptySetupView
        } else if appStore.filteredApps.isEmpty && !appStore.isScanning {
            if appStore.searchText.isEmpty {
                noAppsView
            } else {
                noResultsView
            }
        } else if showGroupedByCategory {
            groupedContentView
        } else {
            switch appStore.viewMode {
            case .list:
                listView
            case .grid:
                gridView
            case .icons:
                iconsView
            }
        }
    }

    private var emptySetupView: some View {
        VStack(spacing: 20) {
            Image(systemName: "tray.and.arrow.down")
                .font(.system(size: 56))
                .foregroundColor(.accentColor)

            Text("SwiftGreenLauncher")
                .font(.title)
                .fontWeight(.bold)

            Text("选择一个目录来存放和管理你的便携应用")
                .foregroundColor(.secondary)

            Button("选择应用目录") {
                chooseDirectory()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noAppsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "folder")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            Text("目录中未找到 .app 应用")
                .foregroundColor(.secondary)
            Text(appStore.appDirectory?.path ?? "")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.6))

            Button("导入应用") {
                importFromFilePicker()
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noResultsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            Text("未找到匹配的应用")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var groupedContentView: some View {
        ScrollView {
            LazyVStack(spacing: 16, pinnedViews: []) {
                ForEach(appStore.appsGroupedByCategory, id: \.0?.id) { entry in
                    categorySection(category: entry.0, apps: entry.1)
                }
            }
            .padding(16)
        }
    }

    private func categorySection(category: AppCategory?, apps: [AppInfo]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let cat = category {
                    Circle()
                        .fill(Color(hex: cat.colorHex))
                        .frame(width: 10, height: 10)
                    Text(cat.name)
                } else {
                    Image(systemName: "tray")
                        .font(.caption)
                    Text("未分类")
                }
                Text("(\(apps.count))")
                    .foregroundColor(.secondary)
            }
            .font(.headline)

            switch appStore.viewMode {
            case .list:
                LazyVStack(spacing: 8) {
                    ForEach(apps) { app in
                        AppCardView(app: app)
                    }
                }
            case .grid:
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 280, maximum: 400), spacing: 12)
                ], spacing: 12) {
                    ForEach(apps) { app in
                        AppGridView(app: app)
                    }
                }
            case .icons:
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 90, maximum: 120), spacing: 16)
                ], spacing: 16) {
                    ForEach(apps) { app in
                        AppIconView(app: app)
                    }
                }
            }
        }
    }

    private var listView: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(appStore.filteredApps) { app in
                    AppCardView(app: app)
                }
            }
            .padding(16)
        }
    }

    private var gridView: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 280, maximum: 400), spacing: 12)
            ], spacing: 12) {
                ForEach(appStore.filteredApps) { app in
                    AppGridView(app: app)
                }
            }
            .padding(16)
        }
    }

    private var iconsView: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 90, maximum: 120), spacing: 16)
            ], spacing: 16) {
                ForEach(appStore.filteredApps) { app in
                    AppIconView(app: app)
                }
            }
            .padding(16)
        }
    }

    private func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.title = "选择应用存放目录"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            appStore.saveDirectoryBookmark(for: url)
            appStore.appDirectory = url
        }
    }

    private func importFromFilePicker() {
        let panel = NSOpenPanel()
        panel.title = "选择要导入的 .app 文件"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.application]

        if panel.runModal() == .OK {
            appStore.addImportSources(panel.urls, action: .copy)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var urls: [URL] = []
        let group = DispatchGroup()

        for provider in providers {
            group.enter()
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url {
                    urls.append(url)
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            let appUrls = urls.filter { $0.pathExtension == "app" }
            if !appUrls.isEmpty {
                appStore.addImportSources(appUrls, action: .copy)
            }
        }
        return true
    }

    private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        guard let menu = NSApp.mainMenu else { return }
        for item in menu.items {
            guard let submenu = item.submenu else { continue }
            for subItem in submenu.items {
                let title = subItem.title.lowercased()
                if subItem.identifier?.rawValue == "preferences"
                    || title.contains("settings")
                    || title.contains("preferences")
                    || title.contains("设置")
                    || title.contains("偏好") {
                    if let action = subItem.action {
                        NSApp.sendAction(action, to: subItem.target, from: nil)
                        return
                    }
                }
            }
        }
    }
}
