// MontereyCompat.swift
// Veylit Legacy — Backwards compatibility extensions for macOS Monterey (12.0+)
// Preserves modern SwiftUI interface semantics while running on macOS 12.0+ and Intel x86_64.

import AppKit
import SwiftUI
import Combine

// MARK: - LabeledContent Shim for macOS 12

public struct LabeledContent<Label: View, Content: View>: View {
    private let label: Label
    private let content: Content

    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.content = content()
    }

    public var body: some View {
        HStack(alignment: .center) {
            label
            Spacer(minLength: 12)
            content
        }
    }
}

extension LabeledContent where Label == Text {
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(content: content, label: { Text(titleKey) })
    }

    public init<S>(_ title: S, @ViewBuilder content: () -> Content) where S: StringProtocol {
        self.init(content: content, label: { Text(title) })
    }
}

// MARK: - Color & Gradient Extensions

extension Color {
    /// Provides .gradient on Color for macOS 12
    public var gradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: self, location: 0),
                .init(color: self.opacity(0.82), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Blends two SwiftUI colors on macOS 12
    public func mix(_ other: Color, _ amount: Double) -> Color {
        let t = max(0, min(1, amount))
        let c1 = NSColor(self).usingColorSpace(.deviceRGB) ?? NSColor(self)
        let c2 = NSColor(other).usingColorSpace(.deviceRGB) ?? NSColor(other)

        let r = c1.redComponent * (1 - t) + c2.redComponent * t
        let g = c1.greenComponent * (1 - t) + c2.greenComponent * t
        let b = c1.blueComponent * (1 - t) + c2.blueComponent * t
        let a = c1.alphaComponent * (1 - t) + c2.alphaComponent * t

        return Color(NSColor(deviceRed: r, green: g, blue: b, alpha: a))
    }
}

// MARK: - Typography & Monospace Extensions

extension Text {
    public func monospaced() -> Text {
        self.font(.system(.body, design: .monospaced))
    }
}

extension Font {
    public func monospaced() -> Font {
        .system(.caption, design: .monospaced)
    }
}

extension View {
    @ViewBuilder
    public func fontWeight(_ weight: Font.Weight) -> some View {
        self.font(.system(.body, design: .default).weight(weight))
    }

    /// Two-style foregroundStyle compatibility shim
    @ViewBuilder
    public func foregroundStyle<S1: ShapeStyle, S2: ShapeStyle>(_ primary: S1, _ secondary: S2) -> some View {
        self.foregroundStyle(primary)
    }
}

// MARK: - Symbol Effects & Content Transitions (macOS 14+ gracefully degraded)

public struct MontereyContentTransition {
    public static var opacity: MontereyContentTransition { .init() }
    public static func numericText(countsDown: Bool = false) -> MontereyContentTransition { .init() }
    public static func symbolEffect(_ effect: Any) -> MontereyContentTransition { .init() }
}

public struct MontereySymbolEffect {
    public static var replace: MontereySymbolEffect { .init() }
    public static var pulse: MontereySymbolEffect { .init() }
    public static var bounce: MontereySymbolEffect { .init() }
    public static var variableColor: MontereySymbolEffect { .init() }
    public var iterative: MontereySymbolEffect { self }
    public var offUp: MontereySymbolEffect { self }
}

public struct MontereySymbolEffectOptions {
    public static var repeating: MontereySymbolEffectOptions { .init() }
}

extension View {
    @ViewBuilder
    public func contentTransition(_ transition: MontereyContentTransition) -> some View {
        self
    }

    @ViewBuilder
    public func symbolEffect(_ effect: MontereySymbolEffect, options: MontereySymbolEffectOptions = .repeating, isActive: Bool = true) -> some View {
        self
    }

    @ViewBuilder
    public func symbolEffect<V: Equatable>(_ effect: MontereySymbolEffect, value: V) -> some View {
        self
    }
}

// MARK: - Launch At Login Compatibility (Monterey + Ventura/Sonoma)

public enum LaunchAtLogin {
    private static var plistPath: String {
        let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
        return library.appendingPathComponent("LaunchAgents/app.veylit.legacy.plist").path
    }

    public static var isEnabled: Bool {
        #if canImport(ServiceManagement)
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        #endif
        return FileManager.default.fileExists(atPath: plistPath)
    }

    public static func setEnabled(_ enabled: Bool) {
        #if canImport(ServiceManagement)
        if #available(macOS 13.0, *) {
            do {
                if enabled { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
                return
            } catch {
                NSLog("[Veylit] SMAppService registration failed: %@", error.localizedDescription)
            }
        }
        #endif

        let path = plistPath
        if enabled {
            let appPath = Bundle.main.bundleURL.path
            let execPath = Bundle.main.executableURL?.path ?? "\(appPath)/Contents/MacOS/Veylit"
            let plist: [String: Any] = [
                "Label": "app.veylit.legacy",
                "ProgramArguments": [execPath],
                "RunAtLoad": true,
                "ProcessType": "Interactive"
            ]
            let dir = (path as NSString).deletingLastPathComponent
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            (plist as NSDictionary).write(toFile: path, atomically: true)
        } else {
            try? FileManager.default.removeItem(atPath: path)
        }
    }
}

// MARK: - ObservationIgnored Fallback

#if !canImport(Observation)
@propertyWrapper
public struct ObservationIgnored<T> {
    public var wrappedValue: T
    public init(wrappedValue: T) { self.wrappedValue = wrappedValue }
}
#endif
