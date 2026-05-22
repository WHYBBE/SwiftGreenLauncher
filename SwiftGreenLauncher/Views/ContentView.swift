import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appStore: AppStore
    @Environment(\.openSettings) private var openSettingsAction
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
            if dragOver && !appStore.directories.isEmpty {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [10]))
                    .foregroundColor(.accentColor)
                    .padding(8)
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.accentColor)
                            Text(L10n.dropToImport)
                                .font(.headline)
                                .foregroundColor(.accentColor)
                        }
                    }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let hovered = appStore.hoveredApp {
                HStack(spacing: 6) {
                    Text(hovered.displayName)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text("·")
                        .foregroundColor(.secondary.opacity(0.5))
                    Text(L10n.doubleClickLaunch)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(nsColor: .controlBackgroundColor).opacity(0.8))
                )
                .padding(12)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.15), value: appStore.hoveredApp != nil)
            }
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(selection: $appStore.selectedCategory) {
                Section(L10n.directories) {
                    Label(L10n.allApps, systemImage: "app.dashed")
                        .tag(SidebarSelection.all)

                    ForEach(appStore.directories) { dir in
                        Label(dir.name, systemImage: "folder")
                            .tag(SidebarSelection.directory(dir.id))
                    }
                }

                Section(L10n.categories) {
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
                    openSettingsAction()
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help(L10n.categorySettings)
            }
            .padding(10)
        }
        .frame(minWidth: 160)
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            TextField(L10n.searchApps, text: $appStore.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 180)

            sortMenu

            Spacer()

            if appStore.isScanning {
                ProgressView()
                    .controlSize(.small)
                Text(L10n.scanning)
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("\(appStore.filteredApps.count) \(L10n.appCount)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Toggle(isOn: $showGroupedByCategory) {
                Image(systemName: "rectangle.split.1x2")
            }
            .toggleStyle(.button)
            .help(L10n.groupByCategory)

            viewModePicker

            Button {
                importFromFilePicker()
            } label: {
                Image(systemName: "square.and.arrow.down")
            }
            .buttonStyle(.borderless)
            .help(L10n.importApp)
            .disabled(appStore.activeDirectories.isEmpty)

            Button {
                withAnimation { appStore.scanForApps() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help(L10n.rescan)

            Button {
                chooseDirectory()
            } label: {
                Image(systemName: "folder.badge.plus")
            }
            .buttonStyle(.borderless)
            .help(L10n.selectAppDir)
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
        .help(L10n.sortBy)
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
        .help(L10n.switchView)
    }

    @ViewBuilder
    private var mainContent: some View {
        if appStore.directories.isEmpty {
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

            Text(L10n.welcomeTitle)
                .foregroundColor(.secondary)

            Button(L10n.selectDir) {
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
            Text(L10n.noAppsFound)
                .foregroundColor(.secondary)
            Text(appStore.directories.first?.path ?? "")
                .font(.caption)
                .foregroundColor(.secondary.opacity(0.6))

            Button(L10n.importApp) {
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
            Text(L10n.noResults)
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
                    Text(L10n.uncategorized)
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
        panel.title = L10n.selectDirPanel
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            let name = url.deletingPathExtension().lastPathComponent
            appStore.addDirectory(name: name, path: url.path)
        }
    }

    private func importFromFilePicker() {
        let panel = NSOpenPanel()
        panel.title = L10n.selectAppPanel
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

}
