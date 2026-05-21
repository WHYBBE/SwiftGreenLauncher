import Foundation

struct AppImporter {
    static func prepareImport(sourceURLs: [URL], action: ImportAction, existingApps: [AppInfo]) -> [ImportTask] {
        sourceURLs.compactMap { url in
            guard url.pathExtension == "app" else { return nil }
            let existing = existingApps.first { $0.identifier == AppInfoExtractor.extractIdentifier(from: url) }
            return ImportTask(sourceURL: url, action: action, resolution: .replace, existingApp: existing)
        }
    }

    static func execute(tasks: [ImportTask], destinationDir: URL) -> [ImportResult] {
        let accessing = destinationDir.startAccessingSecurityScopedResource()
        defer {
            if accessing { destinationDir.stopAccessingSecurityScopedResource() }
        }

        return tasks.map { task in
            let sourceAccessing = task.sourceURL.startAccessingSecurityScopedResource()
            defer {
                if sourceAccessing { task.sourceURL.stopAccessingSecurityScopedResource() }
            }

            let fm = FileManager.default
            let destName = resolveDestinationName(task: task, dir: destinationDir)
            let destURL = destinationDir.appendingPathComponent(destName)

            switch task.resolution {
            case .skip:
                return ImportResult(task: task, success: true, message: L10n.skipped, destinationURL: nil)

            case .replace:
                if fm.fileExists(atPath: destURL.path) {
                    do {
                        try fm.removeItem(at: destURL)
                    } catch {
                        return ImportResult(task: task, success: false, message: L10n.cannotDeleteOld(error.localizedDescription), destinationURL: nil)
                    }
                }
                return performTransfer(task: task, to: destURL)

            case .keepBoth:
                let newName = uniqueName(for: task.appName, in: destinationDir)
                let newDest = destinationDir.appendingPathComponent(newName)
                return performTransfer(task: task, to: newDest)
            }
        }
    }

    private static func performTransfer(task: ImportTask, to destURL: URL) -> ImportResult {
        let fm = FileManager.default
        do {
            switch task.action {
            case .copy:
                try fm.copyItem(at: task.sourceURL, to: destURL)
            case .move:
                try fm.moveItem(at: task.sourceURL, to: destURL)
            }
            let verb = task.action == .copy ? L10n.copied : L10n.moved
            let extra = task.isUpdate ? L10n.updated : ""
            return ImportResult(task: task, success: true, message: "\(verb)\(extra)", destinationURL: destURL)
        } catch {
            return ImportResult(task: task, success: false, message: L10n.importFailed(error.localizedDescription), destinationURL: nil)
        }
    }

    private static func resolveDestinationName(task: ImportTask, dir: URL) -> String {
        let appName = task.sourceURL.deletingPathExtension().lastPathComponent
        if task.resolution == .keepBoth {
            return uniqueName(for: appName, in: dir) + ".app"
        }
        return appName + ".app"
    }

    private static func uniqueName(for name: String, in dir: URL) -> String {
        let fm = FileManager.default
        var candidate = name
        var counter = 1
        while fm.fileExists(atPath: dir.appendingPathComponent(candidate + ".app").path) {
            counter += 1
            candidate = "\(name) (\(counter))"
        }
        return candidate
    }
}
