import SwiftUI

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

    @Published var importTasks: [ImportTask] = []
    @Published var importResults: [ImportResult] = []
    @Published var isImporting = false
    @Published var showImportSheet = false

    private let directoryKey = "SwiftGreenLauncher.appDirectory"
    private let bookmarkKey = "SwiftGreenLauncher.directoryBookmark"
    private var directoryAccessScope: Any?

    var filteredApps: [AppInfo] {
        guard !searchText.isEmpty else { return apps }
        return apps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.displayName.localizedCaseInsensitiveContains(searchText) ||
            $0.identifier.localizedCaseInsensitiveContains(searchText)
        }
    }

    var appsNeedingUpdate: [AppInfo] {
        apps.filter { app in
            importTasks.contains { $0.existingApp?.id == app.id && $0.resolution != .skip }
        }
    }

    init() {
        loadDirectoryPreference()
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
                self.apps = found.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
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
        let tasks = importTasks
        DispatchQueue.global(qos: .userInitiated).async {
            let results = AppImporter.execute(tasks: tasks, destinationDir: dir)
            DispatchQueue.main.async {
                self.importResults = results
                self.isImporting = false
                self.scanForApps()
            }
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
}
