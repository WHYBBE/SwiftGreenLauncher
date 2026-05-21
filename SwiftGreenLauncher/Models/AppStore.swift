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
    case category(UUID)
}

class AppStore: ObservableObject {
    @Published var apps: [AppInfo] = []
    @Published var appDirectory: URL? {
        didSet {
            if oldValue != appDirectory {
                stopAccessingDirectory()
                saveDirectoryPreference()
                startAccessingAndScan()
            }
        }
    }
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
    @Published var selectedCategory: SidebarSelection = .all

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

    private let directoryKey = "SwiftGreenLauncher.appDirectory"
    private let bookmarkKey = "SwiftGreenLauncher.directoryBookmark"
    private let viewModeKey = "SwiftGreenLauncher.viewMode"
    private let sortFieldKey = "SwiftGreenLauncher.sortField"
    private let sortAscendingKey = "SwiftGreenLauncher.sortAscending"
    private let categoriesKey = "SwiftGreenLauncher.categories"
    private let appCategoryMapKey = "SwiftGreenLauncher.appCategoryMap"
    private let languageKey = "SwiftGreenLauncher.language"
    private let appearanceKey = "SwiftGreenLauncher.appearance"
    private var directoryAccessScope: Any?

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

    var appsNeedingUpdate: [AppInfo] {
        apps.filter { app in
            importTasks.contains { $0.existingApp?.id == app.id && $0.resolution != .skip }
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
        loadCategories()
        loadAppCategoryMap()
        loadDirectoryPreference()
        L10n.setLanguage(appLanguage)
        applyAppearance()
    }

    func scanForApps() {
        guard let dir = appDirectory else {
            apps = []
            return
        }
        isScanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let found = AppScanner.scan(directory: dir)
            DispatchQueue.main.async {
                self.apps = found
                self.isScanning = false
            }
        }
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
        guard let dir = appDirectory else { return }
        isImporting = true
        isScanning = true
        let tasks = importTasks
        DispatchQueue.global(qos: .userInitiated).async {
            let results = AppImporter.execute(tasks: tasks, destinationDir: dir)
            let found = AppScanner.scan(directory: dir)
            DispatchQueue.main.async {
                self.importResults = results
                self.isImporting = false
                self.apps = found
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

    func saveDirectoryBookmark(for url: URL) {
        do {
            let data = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(data, forKey: bookmarkKey)
        } catch {
            print("Bookmark save failed: \(error)")
        }
    }

    func startAccessingDirectory() -> Bool {
        guard let dir = appDirectory else { return false }
        if dir.startAccessingSecurityScopedResource() {
            directoryAccessScope = dir
            return true
        }
        return false
    }

    func stopAccessingDirectory() {
        if let scope = directoryAccessScope as? URL {
            scope.stopAccessingSecurityScopedResource()
        }
        directoryAccessScope = nil
    }

    private func startAccessingAndScan() {
        if let dir = appDirectory, dir.startAccessingSecurityScopedResource() {
            directoryAccessScope = dir
            scanForApps()
        } else if appDirectory != nil {
            scanForApps()
        }
    }

    private func saveDirectoryPreference() {
        if let url = appDirectory {
            UserDefaults.standard.set(url.path, forKey: directoryKey)
            saveDirectoryBookmark(for: url)
        } else {
            UserDefaults.standard.removeObject(forKey: directoryKey)
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
        }
    }

    private func loadDirectoryPreference() {
        if let data = UserDefaults.standard.data(forKey: bookmarkKey) {
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: data,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                appDirectory = url
                return
            } catch {
                print("Bookmark load failed: \(error)")
            }
        }
        if let path = UserDefaults.standard.string(forKey: directoryKey) {
            appDirectory = URL(fileURLWithPath: path)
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

    private func applyAppearance() {
        if let appearance = appAppearance.nsAppearance {
            NSApp.appearance = appearance
        } else {
            NSApp.appearance = nil
        }
        NSApp.windows.forEach { $0.invalidateShadow() }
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
