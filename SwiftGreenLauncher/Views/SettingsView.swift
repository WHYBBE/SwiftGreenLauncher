import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appStore: AppStore

    var body: some View {
        Form {
            Section {
                HStack {
                    if let dir = appStore.appDirectory {
                        Text(dir.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } else {
                        Text("未选择目录").foregroundColor(.secondary)
                    }

                    Spacer()

                    Button("选择目录...") {
                        chooseDirectory()
                    }

                    if appStore.appDirectory != nil {
                        Button("清除") {
                            appStore.appDirectory = nil
                        }
                    }
                }
            } header: {
                Text("应用存放目录")
            } footer: {
                Text("选择一个目录用于存放你的 .app 应用，扫描后即可在此管理它们。")
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 150)
    }

    private func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.title = "选择应用存放目录"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            appStore.appDirectory = url
        }
    }
}
