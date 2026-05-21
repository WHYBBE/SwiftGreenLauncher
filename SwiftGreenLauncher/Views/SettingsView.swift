import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var appStore: AppStore
    private enum Tab: Hashable {
        case general, appearance, categories
    }

    var body: some View {
        TabView {
            GeneralSettingsTab()
                .tabItem {
                    Label(L10n.general, systemImage: "gear")
                }
                .tag(Tab.general)

            AppearanceSettingsTab()
                .tabItem {
                    Label(L10n.appearance, systemImage: "circle.lefthalf.filled")
                }
                .tag(Tab.appearance)

            CategorySettingsTab()
                .tabItem {
                    Label(L10n.categories, systemImage: "tag")
                }
                .tag(Tab.categories)
        }
    }
}

struct GeneralSettingsTab: View {
    @EnvironmentObject var appStore: AppStore
    @State private var newDirName = ""
    @State private var showEditDir: DirectoryConfig?
    @State private var editName = ""
    @State private var showDuplicateAlert = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.addDir)
                    .font(.headline)
                    .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    TextField(L10n.dirNamePlaceholder, text: $newDirName)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 160)

                    Button(L10n.add) {
                        addDirectory()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(newDirName.isEmpty)
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 16)
            .padding(.bottom, 12)

            Divider()

            if appStore.directories.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 28))
                        .foregroundColor(.secondary)
                    Text(L10n.noDirs)
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(appStore.directories) { dir in
                        HStack(spacing: 8) {
                            if showEditDir?.id == dir.id {
                                TextField(L10n.dirName, text: $editName)
                                    .textFieldStyle(.roundedBorder)
                                    .onSubmit { finishEditDir(dir) }

                                Button { finishEditDir(dir) } label: {
                                    Image(systemName: "checkmark.circle.fill")
                                }
                                .buttonStyle(.borderless)
                                .foregroundColor(.green)

                                Button { showEditDir = nil } label: {
                                    Image(systemName: "xmark.circle.fill")
                                }
                                .buttonStyle(.borderless)
                                .foregroundColor(.secondary)
                            } else {
                                Image(systemName: "folder")
                                    .foregroundColor(.secondary)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(dir.name)
                                        .font(.callout)
                                    Text(dir.path)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                let count = appStore.apps.filter { $0.bundlePath.path.hasPrefix(dir.path) }.count
                                Text(L10n.appsInDir(count))
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Button { startEditDir(dir) } label: {
                                    Image(systemName: "pencil")
                                }
                                .buttonStyle(.borderless)

                                Button(role: .destructive) {
                                    appStore.removeDirectory(dir)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                .listStyle(.inset)
            }
        }
        .frame(width: 480, height: 420)
        .alert(L10n.dirDuplicate, isPresented: $showDuplicateAlert) {
            Button(L10n.done, role: .cancel) {}
        } message: {
            Text(L10n.dirDuplicateMsg)
        }
    }

    private func addDirectory() {
        let panel = NSOpenPanel()
        panel.title = L10n.selectDirPanel
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            let name = newDirName.isEmpty ? url.deletingPathExtension().lastPathComponent : newDirName
            if !appStore.addDirectory(name: name, path: url.path) {
                showDuplicateAlert = true
            }
            newDirName = ""
        }
    }

    private func startEditDir(_ dir: DirectoryConfig) {
        showEditDir = dir
        editName = dir.name
    }

    private func finishEditDir(_ dir: DirectoryConfig) {
        guard !editName.isEmpty else { return }
        appStore.updateDirectory(DirectoryConfig(id: dir.id, name: editName, path: dir.path))
        showEditDir = nil
    }
}

struct AppearanceSettingsTab: View {
    @EnvironmentObject var appStore: AppStore

    var body: some View {
        Form {
            Section {
                Picker(L10n.language, selection: $appStore.appLanguage) {
                    ForEach(AppLanguage.allCases, id: \.self) { lang in
                        Text(lang.label).tag(lang)
                    }
                }
                .pickerStyle(.radioGroup)
            } header: {
                Text(L10n.language)
            }

            Section {
                ForEach(AppAppearance.allCases, id: \.self) { mode in
                    HStack(spacing: 10) {
                        Image(systemName: mode.icon)
                            .frame(width: 20)
                        Text(mode.label)
                        Spacer()
                        if appStore.appAppearance == mode {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation { appStore.appAppearance = mode }
                    }
                }
            } header: {
                Text(L10n.appearance)
            }
        }
        .formStyle(.grouped)
        .frame(width: 350, height: 250)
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
                Text(L10n.newCategory)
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

                    TextField(L10n.categoryName, text: $newCategoryName)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { addCategory() }

                    Toggle(L10n.collapsed, isOn: $newCategoryCollapsed)
                        .toggleStyle(.checkbox)
                        .font(.caption)

                    Button(L10n.add) {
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
                    Text(L10n.noCategories)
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

                TextField(L10n.sortName, text: $editName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { finishEditing() }

                Toggle(L10n.collapsed, isOn: $editCollapsed)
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
                    Text(L10n.collapsedBadge)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                let count = appStore.apps.filter { (appStore.appCategoryMap[$0.identifier] ?? []).contains(cat.id) }.count
                if count > 0 {
                    Text("\(count) \(L10n.appsInCategory)")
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
                .help(L10n.randomColor)
            }
        }
        .padding(12)
        .frame(width: 280)
    }
}
