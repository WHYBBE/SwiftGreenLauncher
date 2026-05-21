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
                Text(L10n.importApps)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text(L10n.updatableCount(appStore.importTasks.filter({ $0.isUpdate }).count))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    if appStore.directories.count > 1 {
                        Picker(L10n.importTo, selection: $appStore.importTargetDirID) {
                            ForEach(appStore.directories) { dir in
                                Text(dir.name).tag(dir.id as UUID?)
                            }
                        }
                        .lineLimit(1)
                    }
                }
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
                Text(L10n.importResult(successCount, failCount))
                    .font(.caption)
                    .foregroundColor(failCount > 0 ? .red : .green)
            }
            Spacer()

            if appStore.importResults.isEmpty {
                Button(L10n.cancel) { dismiss() }
                    .buttonStyle(.bordered)

                Button(L10n.startImport) {
                    appStore.executeImport()
                }
                .buttonStyle(.borderedProminent)
                .disabled(appStore.isImporting || appStore.importTasks.isEmpty)
            } else {
                Button(L10n.done) {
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
                         Text(L10n.currentVersion)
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
                 Text(L10n.newApp)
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
            Button(L10n.replaceOld) {
                appStore.updateConflictResolution(for: task, resolution: .replace)
            }
            Button(L10n.keepBoth) {
                appStore.updateConflictResolution(for: task, resolution: .keepBoth)
            }
            Button(L10n.skip) {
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
        case .replace: return L10n.replace
        case .skip: return L10n.skip
        case .keepBoth: return L10n.keepBoth
        }
    }
}
