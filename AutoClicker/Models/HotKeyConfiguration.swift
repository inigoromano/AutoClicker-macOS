import Carbon.HIToolbox
import Foundation

struct HotKeyModifiers: OptionSet, Codable, Hashable, Sendable {
    let rawValue: UInt8

    static let command = HotKeyModifiers(rawValue: 1 << 0)
    static let option = HotKeyModifiers(rawValue: 1 << 1)
    static let control = HotKeyModifiers(rawValue: 1 << 2)
    static let shift = HotKeyModifiers(rawValue: 1 << 3)

    static let defaultModifiers: HotKeyModifiers = [.control, .option]

    var carbonValue: UInt32 {
        var value: UInt32 = 0
        if contains(.command) { value |= UInt32(cmdKey) }
        if contains(.option) { value |= UInt32(optionKey) }
        if contains(.control) { value |= UInt32(controlKey) }
        if contains(.shift) { value |= UInt32(shiftKey) }
        return value
    }

    var displayName: String {
        var symbols: [String] = []
        if contains(.control) { symbols.append("Control") }
        if contains(.option) { symbols.append("Option") }
        if contains(.shift) { symbols.append("Shift") }
        if contains(.command) { symbols.append("Command") }
        return symbols.joined(separator: "-")
    }
}

enum HotKeyKey: String, Codable, CaseIterable, Identifiable, Sendable {
    case a, b, c, d, e, f, g, h, i, j, k, l, m
    case n, o, p, q, r, s, t, u, v, w, x, y, z
    case f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12

    var id: String { rawValue }

    var displayName: String {
        rawValue.uppercased()
    }

    var keyCode: UInt32 {
        switch self {
        case .a: UInt32(kVK_ANSI_A)
        case .b: UInt32(kVK_ANSI_B)
        case .c: UInt32(kVK_ANSI_C)
        case .d: UInt32(kVK_ANSI_D)
        case .e: UInt32(kVK_ANSI_E)
        case .f: UInt32(kVK_ANSI_F)
        case .g: UInt32(kVK_ANSI_G)
        case .h: UInt32(kVK_ANSI_H)
        case .i: UInt32(kVK_ANSI_I)
        case .j: UInt32(kVK_ANSI_J)
        case .k: UInt32(kVK_ANSI_K)
        case .l: UInt32(kVK_ANSI_L)
        case .m: UInt32(kVK_ANSI_M)
        case .n: UInt32(kVK_ANSI_N)
        case .o: UInt32(kVK_ANSI_O)
        case .p: UInt32(kVK_ANSI_P)
        case .q: UInt32(kVK_ANSI_Q)
        case .r: UInt32(kVK_ANSI_R)
        case .s: UInt32(kVK_ANSI_S)
        case .t: UInt32(kVK_ANSI_T)
        case .u: UInt32(kVK_ANSI_U)
        case .v: UInt32(kVK_ANSI_V)
        case .w: UInt32(kVK_ANSI_W)
        case .x: UInt32(kVK_ANSI_X)
        case .y: UInt32(kVK_ANSI_Y)
        case .z: UInt32(kVK_ANSI_Z)
        case .f1: UInt32(kVK_F1)
        case .f2: UInt32(kVK_F2)
        case .f3: UInt32(kVK_F3)
        case .f4: UInt32(kVK_F4)
        case .f5: UInt32(kVK_F5)
        case .f6: UInt32(kVK_F6)
        case .f7: UInt32(kVK_F7)
        case .f8: UInt32(kVK_F8)
        case .f9: UInt32(kVK_F9)
        case .f10: UInt32(kVK_F10)
        case .f11: UInt32(kVK_F11)
        case .f12: UInt32(kVK_F12)
        }
    }
}

struct HotKeyConfiguration: Codable, Equatable, Sendable {
    var key: HotKeyKey = .c
    var modifiers: HotKeyModifiers = .defaultModifiers

    var displayName: String {
        let modifierText = modifiers.displayName
        return modifierText.isEmpty ? key.displayName : "\(modifierText)-\(key.displayName)"
    }
}
