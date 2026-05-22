import SwiftUI

enum ViewMode: String, CaseIterable {
    case list = "list"
    case grid = "grid"
    case icons = "icons"

    var label: String {
        switch self {
        case .list: return L10n.viewList
        case .grid: return L10n.viewGrid
        case .icons: return L10n.viewIcons
        }
    }

    var icon: String {
        switch self {
        case .list: return "list.bullet"
        case .grid: return "square.grid.2x2"
        case .icons: return "square.grid.3x3"
        }
    }
}

enum SortField: String, CaseIterable {
    case displayName = "displayName"
    case identifier = "identifier"
    case shortVersion = "shortVersion"
    case fileSize = "fileSize"
    case lastModified = "lastModified"

    var label: String {
        switch self {
        case .displayName: return L10n.sortName
        case .identifier: return "Bundle ID"
        case .shortVersion: return L10n.sortVersion
        case .fileSize: return L10n.sortSize
        case .lastModified: return L10n.sortModified
        }
    }
}

enum SidebarSelection: Hashable {
    case all
    case directory(UUID)
    case category(UUID)
}

class AppStore: ObservableObject {
    @Published var apps: [AppInfo] = []
    @Published var directories: [DirectoryConfig] = [] {
        didSet { saveDirectories() }
    }
    @Published var selectedCategory: SidebarSelection = .all
    @Published var isScanning = false
    @Published var searchText = ""

    @Published var viewMode: ViewMode = .list {
        didSet { UserDefaults.standard.set(viewMode.rawValue, forKey: viewModeKey) }
    }
    @Published var sortField: SortField = .displayName {
        didSet { UserDefaults.standard.set(sortField.rawValue, forKey: sortFieldKey) }
    }
    @Published var sortAscending: Bool = true {
        didSet { UserDefaults.standard.set(sortAscending, forKey: sortAscendingKey) }
    }

    @Published var categories: [AppCategory] = [] {
        didSet { saveCategories() }
    }
    @Published var appCategoryMap: [String: [UUID]] = [:] {
        didSet { saveAppCategoryMap() }
    }

    @Published var appLanguage: AppLanguage = .zh {
        didSet {
            L10n.setLanguage(appLanguage)
            UserDefaults.standard.set(appLanguage.rawValue, forKey: languageKey)
        }
    }
    @Published var appAppearance: AppAppearance = .system {
        didSet {
            applyAppearance()
            UserDefaults.standard.set(appAppearance.rawValue, forKey: appearanceKey)
        }
    }

    @Published var importTasks: [ImportTask] = []
    @Published var importResults: [ImportResult] = []
    @Published var isImporting = false
    @Published var showImportSheet = false
    @Published var importTargetDirID: UUID?
    @Published var hoveredApp: AppInfo?

    private let directoriesKey = "SwiftGreenLauncher.directories"
    private let viewModeKey = "SwiftGreenLauncher.viewMode"
    private let sortFieldKey = "SwiftGreenLauncher.sortField"
    private let sortAscendingKey = "SwiftGreenLauncher.sortAscending"
    private let categoriesKey = "SwiftGreenLauncher.categories"
    private let appCategoryMapKey = "SwiftGreenLauncher.appCategoryMap"
    private let languageKey = "SwiftGreenLauncher.language"
    private let appearanceKey = "SwiftGreenLauncher.appearance"

    var activeDirectories: [DirectoryConfig] {
        switch selectedCategory {
        case .all:
            return directories
        case .directory(let dirID):
            if let dir = directories.first(where: { $0.id == dirID }) {
                return [dir]
            }
            return directories
        case .category:
            return directories
        }
    }

    var filteredApps: [AppInfo] {
        let base: [AppInfo]
        if searchText.isEmpty {
            base = apps
        } else {
            base = apps.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.displayName.localizedCaseInsensitiveContains(searchText) ||
                $0.identifier.localizedCaseInsensitiveContains(searchText)
            }
        }

        let filtered: [AppInfo]
        switch selectedCategory {
        case .all:
            filtered = base
        case .directory(let dirID):
            if let dir = directories.first(where: { $0.id == dirID }) {
                let dirPath = URL(fileURLWithPath: dir.path).resolvingSymlinksInPath().path
                filtered = base.filter { app in
                    URL(fileURLWithPath: app.bundlePath.path)
                        .resolvingSymlinksInPath()
                        .path
                        .hasPrefix(dirPath)
                }
            } else {
                filtered = base
            }
        case .category(let catID):
            if categories.first(where: { $0.id == catID })?.isCollapsed == true {
                filtered = []
            } else {
                filtered = base.filter { app in
                    (appCategoryMap[app.identifier] ?? []).contains(catID)
                }
            }
        }

        return filtered.sorted { lhs, rhs in
            let result: ComparisonResult
            switch sortField {
            case .displayName:
                result = lhs.displayName.localizedStandardCompare(rhs.displayName)
            case .identifier:
                result = lhs.identifier.localizedStandardCompare(rhs.identifier)
            case .shortVersion:
                result = lhs.shortVersion.localizedStandardCompare(rhs.shortVersion)
            case .fileSize:
                result = lhs.fileSize < rhs.fileSize ? .orderedAscending : (lhs.fileSize > rhs.fileSize ? .orderedDescending : .orderedSame)
            case .lastModified:
                let lDate = lhs.lastModified ?? .distantPast
                let rDate = rhs.lastModified ?? .distantPast
                result = lDate < rDate ? .orderedAscending : (lDate > rDate ? .orderedDescending : .orderedSame)
            }
            return sortAscending ? result == .orderedAscending : result == .orderedDescending
        }
    }

    var appsGroupedByCategory: [(AppCategory?, [AppInfo])] {
        let filtered = self.filteredApps
        let unassigned = filtered.filter { (appCategoryMap[$0.identifier] ?? []).isEmpty }
        let grouped = categories.filter { !$0.isCollapsed }.compactMap { cat -> (AppCategory, [AppInfo])? in
            let appsInCat = filtered.filter { (appCategoryMap[$0.identifier] ?? []).contains(cat.id) }
            return appsInCat.isEmpty ? nil : (cat, appsInCat)
        }
        var result: [(AppCategory?, [AppInfo])] = grouped
        if !unassigned.isEmpty {
            result.append((nil, unassigned))
        }
        return result
    }

    init() {
        loadViewPreferences()
        loadDirectories()
        loadCategories()
        loadAppCategoryMap()
        L10n.setLanguage(appLanguage)
        applyAppearance()
        if !directories.isEmpty {
            scanForApps()
        }
    }

    func scanForApps() {
        let dirs = activeDirectories
        guard !dirs.isEmpty else {
            apps = []
            return
        }
        isScanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            var allFound: [AppInfo] = []
            for dir in dirs {
                let found = AppScanner.scan(directory: dir.url)
                allFound.append(contentsOf: found)
            }
            DispatchQueue.main.async {
                self.apps = allFound
                self.isScanning = false
            }
        }
    }

    func addDirectory(name: String, path: String) -> Bool {
        let resolved = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
        if directories.contains(where: { URL(fileURLWithPath: $0.path).resolvingSymlinksInPath().path == resolved }) {
            return false
        }
        let dir = DirectoryConfig(name: name, path: path)
        directories.append(dir)
        scanForApps()
        return true
    }

    func updateDirectory(_ dir: DirectoryConfig) {
        if let idx = directories.firstIndex(where: { $0.id == dir.id }) {
            directories[idx] = dir
            scanForApps()
        }
    }

    func removeDirectory(_ dir: DirectoryConfig) {
        directories.removeAll { $0.id == dir.id }
        if case .directory(let dirID) = selectedCategory, dirID == dir.id {
            selectedCategory = .all
        }
        scanForApps()
    }

    func launchApp(_ app: AppInfo) {
        NSWorkspace.shared.open(app.bundlePath)
    }

    func revealInFinder(_ app: AppInfo) {
        NSWorkspace.shared.selectFile(app.bundlePath.path, inFileViewerRootedAtPath: "")
    }

    func deleteApp(_ app: AppInfo) {
        let fm = FileManager.default
        do {
            try fm.removeItem(at: app.bundlePath)
            scanForApps()
        } catch {
            print("Delete failed: \(error)")
        }
    }

    func addImportSources(_ urls: [URL], action: ImportAction) {
        let tasks = AppImporter.prepareImport(sourceURLs: urls, action: action, existingApps: apps)
        if tasks.isEmpty { return }
        if importTargetDirID == nil {
            switch selectedCategory {
            case .directory(let dirID):
                importTargetDirID = dirID
            default:
                importTargetDirID = directories.first?.id
            }
        }
        importTasks = tasks
        importResults = []
        showImportSheet = true
    }

    func updateConflictResolution(for task: ImportTask, resolution: ConflictResolution) {
        guard let idx = importTasks.firstIndex(where: { $0.id == task.id }) else { return }
        importTasks[idx] = ImportTask(
            sourceURL: task.sourceURL,
            action: task.action,
            resolution: resolution,
            existingApp: task.existingApp
        )
    }

    func executeImport() {
        guard let targetID = importTargetDirID,
              let dir = directories.first(where: { $0.id == targetID }) else { return }
        isImporting = true
        isScanning = true
        let tasks = importTasks
        let allDirs = directories
        DispatchQueue.global(qos: .userInitiated).async {
            let results = AppImporter.execute(tasks: tasks, destinationDir: dir.url)
            var allFound: [AppInfo] = []
            for d in allDirs {
                let found = AppScanner.scan(directory: d.url)
                allFound.append(contentsOf: found)
            }
            DispatchQueue.main.async {
                self.importResults = results
                self.isImporting = false
                self.apps = allFound
                self.isScanning = false
            }
        }
    }

    func categoriesForApp(_ app: AppInfo) -> [AppCategory] {
        let ids = appCategoryMap[app.identifier] ?? []
        return categories.filter { ids.contains($0.id) }
    }

    func setCategories(_ catIDs: [UUID], for app: AppInfo) {
        appCategoryMap[app.identifier] = catIDs
    }

    func addCategory(name: String, colorHex: String, isCollapsed: Bool = false) {
        let cat = AppCategory(name: name, colorHex: colorHex, isCollapsed: isCollapsed)
        categories.append(cat)
    }

    func updateCategory(_ cat: AppCategory) {
        if let idx = categories.firstIndex(where: { $0.id == cat.id }) {
            categories[idx] = cat
        }
    }

    func deleteCategory(_ cat: AppCategory) {
        categories.removeAll { $0.id == cat.id }
        for key in appCategoryMap.keys {
            appCategoryMap[key]?.removeAll { $0 == cat.id }
        }
    }

    private func applyAppearance() {
        if let appearance = appAppearance.nsAppearance {
            NSApp.appearance = appearance
        } else {
            NSApp.appearance = nil
        }
        NSApp.windows.forEach { $0.invalidateShadow() }
    }

    private func saveDirectories() {
        if let data = try? JSONEncoder().encode(directories) {
            UserDefaults.standard.set(data, forKey: directoriesKey)
        }
    }

    private func loadDirectories() {
        if let data = UserDefaults.standard.data(forKey: directoriesKey),
           let decoded = try? JSONDecoder().decode([DirectoryConfig].self, from: data) {
            directories = decoded
        }
    }

    private func loadViewPreferences() {
        if let raw = UserDefaults.standard.string(forKey: languageKey),
           let lang = AppLanguage(rawValue: raw) {
            appLanguage = lang
        }
        if let raw = UserDefaults.standard.string(forKey: appearanceKey),
           let appearance = AppAppearance(rawValue: raw) {
            appAppearance = appearance
        }
        if let raw = UserDefaults.standard.string(forKey: viewModeKey),
           let mode = ViewMode(rawValue: raw) {
            viewMode = mode
        }
        if let raw = UserDefaults.standard.string(forKey: sortFieldKey),
           let field = SortField(rawValue: raw) {
            sortField = field
        }
        sortAscending = UserDefaults.standard.object(forKey: sortAscendingKey) as? Bool ?? true
    }

    private func saveCategories() {
        if let data = try? JSONEncoder().encode(categories) {
            UserDefaults.standard.set(data, forKey: categoriesKey)
        }
    }

    private func loadCategories() {
        if let data = UserDefaults.standard.data(forKey: categoriesKey),
           let decoded = try? JSONDecoder().decode([AppCategory].self, from: data) {
            categories = decoded
        }
    }

    private func saveAppCategoryMap() {
        if let data = try? JSONEncoder().encode(appCategoryMap) {
            UserDefaults.standard.set(data, forKey: appCategoryMapKey)
        }
    }

    private func loadAppCategoryMap() {
        if let data = UserDefaults.standard.data(forKey: appCategoryMapKey),
           let decoded = try? JSONDecoder().decode([String: [UUID]].self, from: data) {
            appCategoryMap = decoded
        }
    }
}
