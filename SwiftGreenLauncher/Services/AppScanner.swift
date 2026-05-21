import Foundation

struct AppScanner {
    static func scan(directory: URL) -> [AppInfo] {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var results: [AppInfo] = []
        for case let url as URL in enumerator {
            guard url.pathExtension == "app" else { continue }
            removeQuarantineIfNeeded(at: url)
            if let info = AppInfoExtractor.extract(from: url) {
                results.append(info)
            }
        }
        return results
    }

    private static func removeQuarantineIfNeeded(at url: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        process.arguments = ["-r", "-d", "com.apple.quarantine", url.path]
        try? process.run()
        process.waitUntilExit()
    }
}
