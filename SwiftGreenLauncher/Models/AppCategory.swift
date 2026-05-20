import SwiftUI

struct AppCategory: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var colorHex: String
    var isCollapsed: Bool

    init(id: UUID = UUID(), name: String, colorHex: String, isCollapsed: Bool = false) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.isCollapsed = isCollapsed
    }

    var color: Color {
        Color(hex: colorHex)
    }

    static let presetColors: [(name: String, hex: String)] = [
        ("红", "E53935"), ("深红", "B71C1C"), ("玫红", "C62828"),
        ("橙", "FB8C00"), ("深橙", "E65100"), ("琥珀", "FF8F00"),
        ("黄", "FDD835"), ("柠檬", "C0CA33"), ("芒果", "F9A825"),
        ("绿", "43A047"), ("翠绿", "00C853"), ("薄荷", "00BFA5"),
        ("青", "00ACC1"), ("湖蓝", "0097A7"), ("碧蓝", "00838F"),
        ("蓝", "1E88E5"), ("靛蓝", "1565C0"), ("天蓝", "29B6F6"),
        ("紫", "8E24AA"), ("薰衣草", "7B1FA2"), ("兰紫", "6A1B9A"),
        ("粉", "D81B60"), ("桃粉", "EC407A"), ("樱粉", "F48FB1"),
        ("棕", "6D4C41"), ("巧克力", "4E342E"), ("咖啡", "795548"),
        ("灰", "757575"), ("银灰", "9E9E9E"), ("墨灰", "424242"),
    ]

    static func randomHex() -> String {
        let r = Int.random(in: 0x40...0xFF)
        let g = Int.random(in: 0x40...0xFF)
        let b = Int.random(in: 0x40...0xFF)
        return String(format: "%02X%02X%02X", r, g, b)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        for char in cleaned {
            let digit = char.wholeNumberValue ?? 0
            let hexDigit = char.asciiValue.map { $0 >= 65 && $0 <= 70 ? UInt64($0 - 55) : $0 >= 97 && $0 <= 102 ? UInt64($0 - 87) : UInt64(digit) } ?? UInt64(digit)
            int = int * 16 + hexDigit
        }
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
