import SwiftUI

struct SettingsView: View {
    private enum Tab: Hashable {
        case general, categories
    }

    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem {
                    Label("通用", systemImage: "gear")
                }
                .tag(Tab.general)

            CategorySettingsTab()
                .tabItem {
                    Label("分类", systemImage: "tag")
                }
                .tag(Tab.categories)
        }
    }
}

struct GeneralSettingsTab: View {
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
            appStore.saveDirectoryBookmark(for: url)
            appStore.appDirectory = url
        }
    }
}

struct CategorySettingsTab: View {
    @EnvironmentObject var appStore: AppStore
    @State private var newCategoryName = ""
    @State private var newCategoryColorHex = AppCategory.randomHex()
    @State private var newCategoryCollapsed = false
    @State private var showNewColorPicker = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("新建分类")
                    .font(.headline)
                    .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    Button {
                        showNewColorPicker = true
                    } label: {
                        Circle()
                            .fill(Color(hex: newCategoryColorHex))
                            .frame(width: 20, height: 20)
                            .overlay(
                                Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showNewColorPicker) {
                        ColorPickerPopover(selectedHex: $newCategoryColorHex)
                    }

                    TextField("分类名称", text: $newCategoryName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { addCategory() }

                    Toggle("折叠", isOn: $newCategoryCollapsed)
                        .toggleStyle(.checkbox)
                        .font(.caption)

                    Button("添加") {
                        addCategory()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newCategoryName.isEmpty)
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider()

            if appStore.categories.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "tag")
                        .font(.system(size: 28))
                        .foregroundColor(.secondary)
                    Text("暂无分类")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(appStore.categories) { cat in
                        CategoryRow(cat: cat)
                    }
                }
                .listStyle(.inset)
            }
        }
        .frame(width: 480, height: 420)
    }

    private func addCategory() {
        guard !newCategoryName.isEmpty else { return }
        appStore.addCategory(name: newCategoryName, colorHex: newCategoryColorHex, isCollapsed: newCategoryCollapsed)
        newCategoryName = ""
        newCategoryColorHex = AppCategory.randomHex()
        newCategoryCollapsed = false
    }
}

struct CategoryRow: View {
    let cat: AppCategory
    @EnvironmentObject var appStore: AppStore
    @State private var isEditing = false
    @State private var editName = ""
    @State private var editColorHex = ""
    @State private var editCollapsed = false
    @State private var showEditColorPicker = false

    var body: some View {
        HStack(spacing: 8) {
            if isEditing {
                Button {
                    showEditColorPicker = true
                } label: {
                    Circle()
                        .fill(Color(hex: editColorHex))
                        .frame(width: 16, height: 16)
                        .overlay(
                            Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 0.5)
                        )
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showEditColorPicker) {
                    ColorPickerPopover(selectedHex: $editColorHex)
                }

                TextField("名称", text: $editName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { finishEditing() }

                Toggle("折叠", isOn: $editCollapsed)
                    .toggleStyle(.checkbox)
                    .font(.caption)

                Button { finishEditing() } label: {
                    Image(systemName: "checkmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundColor(.green)

                Button { isEditing = false } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundColor(.secondary)
            } else {
                Circle()
                    .fill(Color(hex: cat.colorHex))
                    .frame(width: 12, height: 12)

                Text(cat.name)
                    .font(.callout)

                if cat.isCollapsed {
                    Text("已折叠")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                let count = appStore.apps.filter { (appStore.appCategoryMap[$0.identifier] ?? []).contains(cat.id) }.count
                if count > 0 {
                    Text("\(count) 个应用")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Button { startEditing() } label: {
                    Image(systemName: "pencil")
                }
                .buttonStyle(.borderless)

                Button(role: .destructive) {
                    appStore.deleteCategory(cat)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 2)
    }

    private func startEditing() {
        isEditing = true
        editName = cat.name
        editColorHex = cat.colorHex
        editCollapsed = cat.isCollapsed
    }

    private func finishEditing() {
        guard !editName.isEmpty else { return }
        appStore.updateCategory(AppCategory(id: cat.id, name: editName, colorHex: editColorHex, isCollapsed: editCollapsed))
        isEditing = false
    }
}

struct ColorPickerPopover: View {
    @Binding var selectedHex: String
    private let columns = Array(repeating: GridItem(.fixed(24), spacing: 3), count: 10)

    var body: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(AppCategory.presetColors, id: \.hex) { preset in
                    Circle()
                        .fill(Color(hex: preset.hex))
                        .frame(width: 24, height: 24)
                        .overlay {
                            if selectedHex.uppercased() == preset.hex.uppercased() {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .overlay(
                            Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5)
                        )
                        .onTapGesture { selectedHex = preset.hex }
                        .help(preset.name)
                }
            }

            Divider()

            HStack(spacing: 8) {
                Circle()
                    .fill(Color(hex: selectedHex))
                    .frame(width: 20, height: 20)
                    .overlay(
                        Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 0.5)
                    )

                Text("#")
                    .font(.caption)
                    .foregroundColor(.secondary)

                TextField("HEX", text: $selectedHex)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.caption, design: .monospaced))
                    .frame(width: 68)

                Button {
                    selectedHex = AppCategory.randomHex()
                } label: {
                    Image(systemName: "dice.fill")
                }
                .buttonStyle(.borderless)
                .help("随机颜色")
            }
        }
        .padding(12)
        .frame(width: 280)
    }
}
