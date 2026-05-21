import Foundation

struct AppInfo: Identifiable, Hashable {
    var id: String { bundlePath.path }
    let bundlePath: URL
    let name: String
    let displayName: String
    let identifier: String
    let version: String
    let shortVersion: String
    let minimumSystemVersion: String?
    let executableName: String?
    let iconPath: String?
    let fileSize: Int64
    let lastModified: Date?

    var iconURL: URL? {
        guard let iconPath else { return nil }
        return bundlePath.appendingPathComponent(iconPath)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(bundlePath)
    }

    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool {
        lhs.bundlePath == rhs.bundlePath &&
        lhs.version == rhs.version &&
        lhs.shortVersion == rhs.shortVersion &&
        lhs.fileSize == rhs.fileSize &&
        lhs.lastModified == rhs.lastModified
    }
}
