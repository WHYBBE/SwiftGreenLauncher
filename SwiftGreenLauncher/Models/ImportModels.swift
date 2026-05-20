import Foundation

enum ImportAction {
    case copy
    case move
}

enum ConflictResolution {
    case skip
    case replace
    case keepBoth
}

struct ImportTask: Identifiable {
    let id = UUID()
    let sourceURL: URL
    let action: ImportAction
    let resolution: ConflictResolution
    let existingApp: AppInfo?

    var appName: String {
        sourceURL.deletingPathExtension().lastPathComponent
    }

    var isUpdate: Bool {
        existingApp != nil
    }
}

struct ImportResult: Identifiable {
    let id = UUID()
    let task: ImportTask
    let success: Bool
    let message: String
    let destinationURL: URL?
}
