import Foundation

struct AppInfoExtractor {
    static func extractIdentifier(from appURL: URL) -> String? {
        let fm = FileManager.default
        let plistPath = appURL.appendingPathComponent("Contents/Info.plist")
        guard fm.fileExists(atPath: plistPath.path),
              let data = fm.contents(atPath: plistPath.path),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        return plist["CFBundleIdentifier"] as? String
    }

    static func extractVersionInfo(from appURL: URL) -> (shortVersion: String, version: String)? {
        let fm = FileManager.default
        let plistPath = appURL.appendingPathComponent("Contents/Info.plist")
        guard fm.fileExists(atPath: plistPath.path),
              let data = fm.contents(atPath: plistPath.path),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }
        let sv = plist["CFBundleShortVersionString"] as? String ?? "-"
        let v = plist["CFBundleVersion"] as? String ?? "-"
        return (sv, v)
    }

    static func extract(from appURL: URL) -> AppInfo? {
        let fm = FileManager.default
        let plistPath = appURL.appendingPathComponent("Contents/Info.plist")
        guard fm.fileExists(atPath: plistPath.path),
              let data = fm.contents(atPath: plistPath.path),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else { return nil }

        let name = plist["CFBundleName"] as? String ?? appURL.deletingPathExtension().lastPathComponent
        let displayName = plist["CFBundleDisplayName"] as? String
            ?? plist["CFBundleName"] as? String
            ?? appURL.deletingPathExtension().lastPathComponent
        let identifier = plist["CFBundleIdentifier"] as? String ?? "-"
        let version = plist["CFBundleVersion"] as? String ?? "-"
        let shortVersion = plist["CFBundleShortVersionString"] as? String ?? "-"
        let minimumSystemVersion = plist["LSMinimumSystemVersion"] as? String
        let executableName = plist["CFBundleExecutable"] as? String

        let iconPath = resolveIconPath(plist: plist, appURL: appURL)

        let fileSize = calculateDirectorySize(at: appURL)
        let lastModified = getModificationDate(at: appURL)

        return AppInfo(
            bundlePath: appURL,
            name: name,
            displayName: displayName,
            identifier: identifier,
            version: version,
            shortVersion: shortVersion,
            minimumSystemVersion: minimumSystemVersion,
            executableName: executableName,
            iconPath: iconPath,
            fileSize: fileSize,
            lastModified: lastModified
        )
    }

    private static func resolveIconPath(plist: [String: Any], appURL: URL) -> String? {
        let iconFileName = plist["CFBundleIconFile"] as? String
            ?? plist["AppIcon"] as? String

        guard let icon = iconFileName else { return nil }
        let iconName = icon.hasSuffix(".icns") ? icon : icon + ".icns"
        let fullPath = "Resources/\(iconName)"
        let absolutePath = appURL.appendingPathComponent("Contents/\(fullPath)").path
        if FileManager.default.fileExists(atPath: absolutePath) {
            return "Contents/\(fullPath)"
        }
        return nil
    }

    private static func calculateDirectorySize(at url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
               let size = resourceValues.fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    private static func getModificationDate(at url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }
}
