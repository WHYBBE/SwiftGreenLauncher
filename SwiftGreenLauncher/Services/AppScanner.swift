import Foundation

struct AppScanner {
    static func scan(directory: URL) -> [AppInfo] {
        let accessing = directory.startAccessingSecurityScopedResource()
        defer {
            if accessing { directory.stopAccessingSecurityScopedResource() }
        }

        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var results: [AppInfo] = []
        for case let url as URL in enumerator {
            guard url.pathExtension == "app" else { continue }
            if let info = AppInfoExtractor.extract(from: url) {
                results.append(info)
            }
        }
        return results
    }
}
