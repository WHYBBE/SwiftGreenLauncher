import SwiftUI

struct CategoryPickerView: View {
    let app: AppInfo
    @EnvironmentObject var appStore: AppStore
    @Environment(\.dismiss) private var dismiss

    private var selectedCatIDs: [UUID] {
        appStore.appCategoryMap[app.identifier] ?? []
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(app.displayName)
                .font(.headline)
                .lineLimit(1)

            if appStore.categories.isEmpty {
                Text(L10n.noCategoriesCreate)
                    .foregroundColor(.secondary)
                    .font(.callout)
            } else {
                List(appStore.categories, id: \.id) { cat in
                    let isSelected = selectedCatIDs.contains(cat.id)
                    Button {
                        toggleCategory(cat.id)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isSelected ? "checkmark.square" : "square")
                                .foregroundColor(isSelected ? Color(hex: cat.colorHex) : .secondary)
                            Circle()
                                .fill(Color(hex: cat.colorHex))
                                .frame(width: 10, height: 10)
                            Text(cat.name)
                                .foregroundColor(.primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.inset)
                .frame(minHeight: 120)
            }

            HStack {
                Button(L10n.done) {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)

                if !selectedCatIDs.isEmpty {
                    Button(L10n.clearAllCategories) {
                        appStore.setCategories([], for: app)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .frame(minWidth: 250)
    }

    private func toggleCategory(_ catID: UUID) {
        var current = selectedCatIDs
        if current.contains(catID) {
            current.removeAll { $0 == catID }
        } else {
            current.append(catID)
        }
        appStore.setCategories(current, for: app)
    }
}
