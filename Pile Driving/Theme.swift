import SwiftUI
#if canImport(UIKit)
import UIKit
import SafariServices
#endif

#if canImport(UIKit)
typealias AppKeyboardType = UIKeyboardType
#else
enum AppKeyboardType {
    case `default`
    case decimalPad
    case numberPad
    case numbersAndPunctuation
}
#endif

extension View {
    @ViewBuilder
    func appKeyboardType(_ keyboard: AppKeyboardType) -> some View {
        #if canImport(UIKit)
        self.keyboardType(keyboard)
        #else
        self
        #endif
    }
}

extension Color {
    /// Skip's Kotlin transpiler can't merge an `init` extension onto a type from another
    /// module, so this is a static factory instead of `init(hex:)`.
    static func hex(_ hex: UInt32) -> Color {
        Color(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Theme {
    static let bg = Color.hex(0x12161A)
    static let surface = Color.hex(0x1B2127)
    static let surfaceRaised = Color.hex(0x232A31)
    static let line = Color.hex(0x323B44)
    static let text = Color.hex(0xEDEFF1)
    static let textDim = Color.hex(0x8A94A0)
    static let textFaint = Color.hex(0x5C6670)
    static let accent = Color.hex(0xFF7A1A)
    static let accentDim = Color.hex(0x7A4322)
    static let accentText = Color.hex(0x1A0F06)
    static let good = Color.hex(0x3DDC97)
    static let warn = Color.hex(0xFFC24B)
    static let alertRed = Color.hex(0xFF3B30)
    static let alertDark = Color.hex(0xB91C1C)
    static let alertDarker = Color.hex(0x4A0A0A)
}

// MARK: - Shared form components

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .heavy))
            .platformKerning(0.5)
            .foregroundStyle(Theme.accent)
            .padding(.top, 22)
            .padding(.bottom, 12)
    }
}

struct FieldLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .platformKerning(0.5)
            .foregroundStyle(Theme.textDim)
    }
}

struct InputBox: ViewModifier {
    var disabled = false
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(Theme.surfaceRaised)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
            .opacity(disabled ? 0.4 : 1)
    }
}

struct ThemedTextField: View {
    var placeholder = ""
    @Binding var text: String
    var keyboard: AppKeyboardType = .default
    var disabled = false

    var body: some View {
        TextField(placeholder, text: $text)
            .appKeyboardType(keyboard)
            .font(.system(size: 16))
            .foregroundStyle(Theme.text)
            .tint(Theme.accent)
            .disabled(disabled)
            .modifier(InputBox(disabled: disabled))
    }
}

struct ThemedNumberField: View {
    @Binding var value: Double
    var disabled = false

    var body: some View {
        TextField("", value: $value, format: .number)
            .appKeyboardType(.decimalPad)
            .font(.system(size: 16))
            .foregroundStyle(Theme.text)
            .tint(Theme.accent)
            .disabled(disabled)
            .modifier(InputBox(disabled: disabled))
    }
}

struct LabeledField<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(label)
            content
        }
        .padding(.bottom, 14)
    }
}

/// Dropdown that looks like the app's inputs; options may carry a separate display label.
struct ThemedPicker: View {
    var options: [String]
    var labels: [String]? = nil
    @Binding var selection: String
    var placeholder = "—"
    var disabled = false

    var displayLabel: String {
        if let i = options.firstIndex(of: selection), let labels { return labels[i] }
        return selection.isEmpty ? placeholder : selection
    }

    var body: some View {
        Menu {
            ForEach(options.indices, id: \.self) { i in
                Button(labels?[i] ?? (options[i].isEmpty ? placeholder : options[i])) {
                    selection = options[i]
                }
            }
        } label: {
            HStack {
                Text(displayLabel)
                    .font(.system(size: 16))
                    .foregroundStyle(selection.isEmpty ? Theme.textDim : Theme.text)
                    .lineLimit(1)
                Spacer()
                // "chevron.up.chevron.down" isn't in Skip's SF Symbol -> Material icon
                // table and fell back to a warning-triangle icon on Android; "chevron.down"
                // alone is mapped and is the conventional single-glyph dropdown indicator.
                Image(systemName: "chevron.down")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textDim)
            }
            .modifier(InputBox(disabled: disabled))
        }
        .disabled(disabled)
    }
}

/// Text/number field paired with an "N/A" checkbox, matching Form 700.15 fields.
struct NAField: View {
    let label: String
    @Binding var text: String
    @Binding var na: Bool
    var numeric = false
    /// Signed values (e.g. elevations below datum) need a keyboard with a minus key.
    var signed = false

    var keyboard: AppKeyboardType {
        if signed { return .numbersAndPunctuation }
        return numeric ? .decimalPad : .default
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(label)
            HStack(spacing: 8) {
                ThemedTextField(text: $text, keyboard: keyboard, disabled: na)
                NACheckbox(na: $na)
            }
        }
        .padding(.bottom, 12)
    }
}

struct NACheckbox: View {
    @Binding var na: Bool
    var body: some View {
        Button {
            na.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: na ? "checkmark.square.fill" : "square")
                    .font(.system(size: 16))
                Text("N/A")
                    .font(.system(size: 12))
            }
            .foregroundStyle(na ? Theme.accent : Theme.textDim)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Buttons & readouts

struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.accentText)
                .frame(maxWidth: .infinity)
                .padding(16)
                .background(Theme.accent)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

struct SmallActionButton: View {
    let title: String
    var accent = false
    var disabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(disabled ? Theme.textFaint : (accent ? Theme.accent : Theme.text))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .padding(.horizontal, 8)
                .background(accent ? Theme.accent.opacity(0.12) : Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(accent ? Theme.accent : Theme.line))
                .opacity(disabled ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

struct ReadoutCard: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .platformKerning(0.5)
                .foregroundStyle(Theme.textFaint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        // Skip's HStack flexible-width negotiation on Android doesn't always split three
        // equal-width siblings evenly the way SwiftUI does on iOS; without a line limit a
        // narrowed card wraps its label/value one character per line instead of clipping.
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
    }
}

/// Header bar used by the sub-screens: left button, centered title, right button.
struct ScreenHeader<Left: View, Right: View>: View {
    let title: String
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right

    var body: some View {
        HStack {
            left.frame(minWidth: 60, alignment: .leading)
            Spacer()
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.text)
            Spacer()
            right.frame(minWidth: 60, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .background(Theme.bg)
        .overlay(alignment: .bottom) { Theme.line.frame(height: 1) }
    }
}

// MARK: - Share sheet & in-app browser

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

#if canImport(UIKit)
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
#else
struct ShareSheet: View {
    let items: [Any]

    var body: some View {
        VStack(spacing: 16) {
            Text("Export Saved")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.text)
            ForEach(urls, id: \.self) { url in
                Text(url.lastPathComponent)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(Theme.textDim)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .background(Theme.bg)
    }

    var urls: [URL] {
        items.compactMap { $0 as? URL }
    }
}

struct SafariView: View {
    let url: URL
    @Environment(\.openURL) var openURL

    var body: some View {
        VStack(spacing: 16) {
            Text("Open Reference")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Theme.text)
            Text(url.absoluteString)
                .font(.system(size: 13))
                .foregroundStyle(Theme.textDim)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Open Link") {
                openURL(url)
            }
        }
        .padding(24)
        .background(Theme.bg)
    }
}
#endif
