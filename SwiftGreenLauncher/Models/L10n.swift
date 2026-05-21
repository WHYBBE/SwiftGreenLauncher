import SwiftUI

enum AppLanguage: String, CaseIterable, Codable {
    case zh = "zh"
    case en = "en"

    var label: String {
        switch self {
        case .zh: return "中文"
        case .en: return "English"
        }
    }
}

enum AppAppearance: String, CaseIterable, Codable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var label: String {
        switch self {
        case .system: return L10n.appearanceSystem
        case .light: return L10n.appearanceLight
        case .dark: return L10n.appearanceDark
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum L10n {
    static var lang: AppLanguage = .zh

    static func setLanguage(_ l: AppLanguage) { lang = l }

    // MARK: - Appearance
    static var appearanceSystem: String { lang == .zh ? "跟随系统" : "System" }
    static var appearanceLight: String { lang == .zh ? "浅色" : "Light" }
    static var appearanceDark: String { lang == .zh ? "深色" : "Dark" }

    // MARK: - General
    static var general: String { lang == .zh ? "通用" : "General" }
    static var categories: String { lang == .zh ? "分类" : "Categories" }
    static var settings: String { lang == .zh ? "设置" : "Settings" }
    static var preferences: String { lang == .zh ? "偏好" : "Preferences" }
    static var cancel: String { lang == .zh ? "取消" : "Cancel" }
    static var delete: String { lang == .zh ? "删除" : "Delete" }
    static var add: String { lang == .zh ? "添加" : "Add" }
    static var done: String { lang == .zh ? "完成" : "Done" }
    static var edit: String { lang == .zh ? "编辑" : "Edit" }
    static var clear: String { lang == .zh ? "清除" : "Clear" }
    static var language: String { lang == .zh ? "语言" : "Language" }
    static var appearance: String { lang == .zh ? "外观" : "Appearance" }

    // MARK: - Sidebar
    static var allApps: String { lang == .zh ? "全部应用" : "All Apps" }
    static var categorySettings: String { lang == .zh ? "分类设置" : "Category Settings" }
    static var uncategorized: String { lang == .zh ? "未分类" : "Uncategorized" }

    // MARK: - Toolbar
    static var searchApps: String { lang == .zh ? "搜索应用..." : "Search apps..." }
    static var scanning: String { lang == .zh ? "扫描中..." : "Scanning..." }
    static var appCount: String { lang == .zh ? "个应用" : "apps" }
    static var groupByCategory: String { lang == .zh ? "按分类分组显示" : "Group by category" }
    static var importApp: String { lang == .zh ? "导入应用" : "Import App" }
    static var rescan: String { lang == .zh ? "重新扫描" : "Rescan" }
    static var selectAppDir: String { lang == .zh ? "选择应用目录" : "Select App Directory" }
    static var sortBy: String { lang == .zh ? "排序方式" : "Sort by" }
    static var switchView: String { lang == .zh ? "切换视图" : "Switch view" }

    // MARK: - Sort
    static var sortName: String { lang == .zh ? "名称" : "Name" }
    static var sortBundleID: String { lang == .zh ? "Bundle ID" : "Bundle ID" }
    static var sortVersion: String { lang == .zh ? "版本" : "Version" }
    static var sortSize: String { lang == .zh ? "大小" : "Size" }
    static var sortModified: String { lang == .zh ? "修改日期" : "Modified" }

    // MARK: - View modes
    static var viewList: String { lang == .zh ? "列表" : "List" }
    static var viewGrid: String { lang == .zh ? "网格" : "Grid" }
    static var viewIcons: String { lang == .zh ? "图标" : "Icons" }

    // MARK: - Empty states
    static var welcomeTitle: String { lang == .zh ? "选择一个目录来存放和管理你的便携应用" : "Choose a directory to store and manage your portable apps" }
    static var selectDir: String { lang == .zh ? "选择应用目录" : "Select App Directory" }
    static var noAppsFound: String { lang == .zh ? "目录中未找到 .app 应用" : "No .app apps found in directory" }
    static var noResults: String { lang == .zh ? "未找到匹配的应用" : "No matching apps found" }
    static var dropToImport: String { lang == .zh ? "拖入 .app 文件以导入" : "Drop .app files to import" }

    // MARK: - Directory
    static var appDirSection: String { lang == .zh ? "应用存放目录" : "App Directory" }
    static var appDirFooter: String { lang == .zh ? "选择一个目录用于存放你的 .app 应用，扫描后即可在此管理它们。" : "Choose a directory to store your .app bundles. Scan to manage them here." }
    static var dirNotSelected: String { lang == .zh ? "未选择目录" : "No directory selected" }
    static var selectDirBtn: String { lang == .zh ? "选择目录..." : "Choose..." }
    static var selectDirPanel: String { lang == .zh ? "选择应用存放目录" : "Select App Directory" }
    static var selectAppPanel: String { lang == .zh ? "选择要导入的 .app 文件" : "Select .app files to import" }

    // MARK: - App actions
    static var launch: String { lang == .zh ? "启动" : "Launch" }
    static var launchApp: String { lang == .zh ? "启动应用" : "Launch App" }
    static var detail: String { lang == .zh ? "详情" : "Details" }
    static var detailInfo: String { lang == .zh ? "详细信息" : "Details" }
    static var revealInFinder: String { lang == .zh ? "在 Finder 中显示" : "Reveal in Finder" }
    static var removeFromDir: String { lang == .zh ? "从目录中移除" : "Remove from Directory" }
    static var setCategory: String { lang == .zh ? "设置分类" : "Set Category" }
    static var setCategoryDots: String { lang == .zh ? "设置分类..." : "Set Category..." }
    static var updatable: String { lang == .zh ? "可更新" : "Updatable" }
    static var doubleClickLaunch: String { lang == .zh ? "双击启动，单击设置分类" : "Double-click to launch, click to set category" }

    // MARK: - App detail
    static var displayName: String { lang == .zh ? "显示名称" : "Display Name" }
    static var bundleIdentifier: String { lang == .zh ? "Bundle Identifier" : "Bundle Identifier" }
    static var build: String { lang == .zh ? "Build" : "Build" }
    static var executable: String { lang == .zh ? "可执行文件" : "Executable" }
    static var minSystemVer: String { lang == .zh ? "最低系统版本" : "Min System Version" }
    static var lastModified: String { lang == .zh ? "最后修改" : "Last Modified" }
    static var path: String { lang == .zh ? "路径" : "Path" }

    // MARK: - Delete confirm
    static var confirmDelete: String { lang == .zh ? "确认删除" : "Confirm Deletion" }
    static func deleteMessage(_ name: String) -> String {
        lang == .zh ? "确定要从管理目录中删除 \"\(name)\" 吗？此操作不可撤销。" : "Are you sure you want to delete \"\(name)\"? This action cannot be undone."
    }

    // MARK: - Category
    static var newCategory: String { lang == .zh ? "新建分类" : "New Category" }
    static var categoryName: String { lang == .zh ? "分类名称" : "Category Name" }
    static var collapsed: String { lang == .zh ? "折叠" : "Collapsed" }
    static var collapsedBadge: String { lang == .zh ? "已折叠" : "Hidden" }
    static var appsInCategory: String { lang == .zh ? "个应用" : "apps" }
    static var noCategories: String { lang == .zh ? "暂无分类" : "No categories yet" }
    static var noCategoriesCreate: String { lang == .zh ? "暂无分类，请先创建" : "No categories. Create one in Settings." }
    static var clearAllCategories: String { lang == .zh ? "清除所有分类" : "Clear All Categories" }
    static var randomColor: String { lang == .zh ? "随机颜色" : "Random Color" }

    // MARK: - Import
    static var importApps: String { lang == .zh ? "导入应用" : "Import Apps" }
    static var importTo: String { lang == .zh ? "导入到" : "Import to" }
    static func updatableCount(_ n: Int) -> String {
        lang == .zh ? "\(n) 个可更新应用" : "\(n) updatable app(s)"
    }
    static func importResult(_ success: Int, _ fail: Int) -> String {
        if fail > 0 {
            return lang == .zh ? "完成: \(success) 成功, \(fail) 失败" : "Done: \(success) succeeded, \(fail) failed"
        }
        return lang == .zh ? "完成: \(success) 成功" : "Done: \(success) succeeded"
    }
    static var startImport: String { lang == .zh ? "开始导入" : "Start Import" }
    static var skipped: String { lang == .zh ? "已跳过" : "Skipped" }
    static var copied: String { lang == .zh ? "已复制" : "Copied" }
    static var moved: String { lang == .zh ? "已移动" : "Moved" }
    static var updated: String { lang == .zh ? "（更新）" : "(updated)" }
    static func cannotDeleteOld(_ error: String) -> String {
        lang == .zh ? "无法删除旧版本: \(error)" : "Cannot remove old version: \(error)"
    }
    static func importFailed(_ error: String) -> String {
        lang == .zh ? "失败: \(error)" : "Failed: \(error)"
    }
    static var currentVersion: String { lang == .zh ? "当前版本:" : "Current:" }
    static var newApp: String { lang == .zh ? "新增" : "New" }
    static var replaceOld: String { lang == .zh ? "替换旧版本" : "Replace old version" }
    static var keepBoth: String { lang == .zh ? "保留两者" : "Keep both" }
    static var skip: String { lang == .zh ? "跳过" : "Skip" }
    static var replace: String { lang == .zh ? "替换" : "Replace" }

    // MARK: - Directories
    static var directories: String { lang == .zh ? "目录" : "Directories" }
    static var dirName: String { lang == .zh ? "目录名称" : "Directory Name" }
    static var dirPath: String { lang == .zh ? "目录路径" : "Directory Path" }
    static var addDir: String { lang == .zh ? "添加目录" : "Add Directory" }
    static var noDirs: String { lang == .zh ? "暂无目录，请添加一个" : "No directories. Add one to get started." }
    static var dirNamePlaceholder: String { lang == .zh ? "例如：工作应用" : "e.g. Work Apps" }
    static func appsInDir(_ n: Int) -> String { lang == .zh ? "\(n) 个应用" : "\(n) app(s)" }
    static var dirDuplicate: String { lang == .zh ? "目录已存在" : "Directory Already Exists" }
    static var dirDuplicateMsg: String { lang == .zh ? "该目录路径已添加过，不能重复添加。" : "This directory path has already been added." }
}
