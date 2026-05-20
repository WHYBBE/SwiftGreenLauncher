import SwiftUI

struct ImportView: View {
    @EnvironmentObject var appStore: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            taskList
            Divider()
            footer
        }
        .frame(minWidth: 500, idealWidth: 600, minHeight: 400)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("导入应用")
                    .font(.headline)
                Text("检测到 \(appStore.importTasks.filter { $0.isUpdate }.count) 个可更新应用")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if appStore.isImporting {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(16)
    }

    private var taskList: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(appStore.importTasks) { task in
                    ImportTaskRow(task: task)
                }
            }
            .padding(12)
        }
    }

    private var footer: some View {
        HStack {
            if !appStore.importResults.isEmpty {
                let successCount = appStore.importResults.filter(\.success).count
                let failCount = appStore.importResults.filter { !$0.success }.count
                Text("完成: \(successCount) 成功\(failCount > 0 ? ", \(failCount) 失败" : "")")
                    .font(.caption)
                    .foregroundColor(failCount > 0 ? .red : .green)
            }
            Spacer()

            if appStore.importResults.isEmpty {
                Button("取消") { dismiss() }
                    .buttonStyle(.bordered)

                Button("开始导入") {
                    appStore.executeImport()
                }
                .buttonStyle(.borderedProminent)
                .disabled(appStore.isImporting || appStore.importTasks.isEmpty)
            } else {
                Button("完成") {
                    appStore.showImportSheet = false
                    appStore.importResults = []
                    appStore.importTasks = []
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
    }
}

struct ImportTaskRow: View {
    let task: ImportTask
    @EnvironmentObject var appStore: AppStore

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: task.isUpdate ? "arrow.triangle.2.circlepath" : "app.dashed")
                .font(.title3)
                .foregroundColor(task.isUpdate ? .orange : .accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(task.appName)
                    .font(.callout)
                    .lineLimit(1)

                if let existing = task.existingApp {
                    HStack(spacing: 4) {
                        Text("当前版本:")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text(existing.shortVersion)
                            .font(.caption2)
                            .fontWeight(.medium)

                        if let newInfo = AppInfoExtractor.extractVersionInfo(from: task.sourceURL) {
                            Text("→")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(newInfo.shortVersion)
                                .font(.caption2)
                                .fontWeight(.medium)
                                .foregroundColor(.orange)
                        }
                    }
                }

                Text(task.sourceURL.deletingLastPathComponent().path)
                    .font(.caption2)
                    .foregroundColor(.secondary.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer()

            if let result = appStore.importResults.first(where: { $0.task.id == task.id }) {
                resultView(result)
            } else if task.isUpdate {
                conflictPicker
            } else {
                Text("新增")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }

    @ViewBuilder
    private func resultView(_ result: ImportResult) -> some View {
        HStack(spacing: 4) {
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(result.success ? .green : .red)
            Text(result.message)
                .font(.caption)
                .foregroundColor(result.success ? .green : .red)
        }
    }

    @ViewBuilder
    private var conflictPicker: some View {
        Menu {
            Button("替换旧版本") {
                appStore.updateConflictResolution(for: task, resolution: .replace)
            }
            Button("保留两者") {
                appStore.updateConflictResolution(for: task, resolution: .keepBoth)
            }
            Button("跳过") {
                appStore.updateConflictResolution(for: task, resolution: .skip)
            }
        } label: {
            Text(task.resolution.label)
                .font(.caption)
                .frame(width: 80)
        }
        .menuStyle(.borderlessButton)
        .disabled(appStore.isImporting)
    }
}

extension ConflictResolution {
    var label: String {
        switch self {
        case .replace: return "替换"
        case .skip: return "跳过"
        case .keepBoth: return "保留两者"
        }
    }
}
