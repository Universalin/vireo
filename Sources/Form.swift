import SwiftUI
import UniformTypeIdentifiers

/// Every settings page is built from these: labels end and controls start on one centre line,
/// both halves equally wide, so the page is symmetric.
enum FormMetrics {
    static let half: CGFloat = 296
    static let gap: CGFloat = 14
    static var width: CGFloat { half * 2 + gap }
}

struct FormGroup<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 10) {
                line
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).fixedSize()
                line
            }
            .padding(.bottom, 3)
            content
        }
        .frame(width: FormMetrics.width)
        .padding(.bottom, 14)
    }

    private var line: some View { Rectangle().fill(.white.opacity(0.11)).frame(height: 1) }
}

struct FormRow<Content: View>: View {
    let label: String
    let note: String?
    let content: Content

    init(_ label: String = "", note: String? = nil, @ViewBuilder content: () -> Content) {
        self.label = label
        self.note = note
        self.content = content()
    }

    var body: some View {
        HStack(alignment: .top, spacing: FormMetrics.gap) {
            Text(label.isEmpty ? "" : label + ":").multilineTextAlignment(.trailing)
                .frame(width: FormMetrics.half, alignment: .trailing).frame(minHeight: 22)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) { content }.frame(minHeight: 22)
                if let note { Note(note).multilineTextAlignment(.leading) }
            }
            .frame(width: FormMetrics.half, alignment: .leading)
        }
    }
}

struct Note: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}

struct Check: View {
    let label: String
    let text: String
    let note: String?
    @Binding var isOn: Bool

    init(_ label: String = "", _ text: String, _ isOn: Binding<Bool>, note: String? = nil) {
        self.label = label
        self.text = text
        self._isOn = isOn
        self.note = note
    }

    var body: some View {
        FormRow(label, note: note) { Toggle(text, isOn: $isOn) }
    }
}

struct Choice<V: Hashable>: View {
    let label: String
    @Binding var value: V
    let options: [(V, String)]
    let note: String?

    init(_ label: String, _ value: Binding<V>, _ options: [(V, String)], note: String? = nil) {
        self.label = label
        self._value = value
        self.options = options
        self.note = note
    }

    var body: some View {
        FormRow(label, note: note) {
            Picker(label, selection: $value) { ForEach(options, id: \.0) { Text($0.1).tag($0.0) } }
                .labelsHidden().frame(width: 220)
        }
    }
}

struct SliderRow: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let unit: String

    init(_ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ step: Double, unit: String = "bodů") {
        self.label = label
        self._value = value
        self.range = range
        self.step = step
        self.unit = unit
    }

    var body: some View {
        FormRow(label) {
            Slider(value: Binding(get: { value }, set: { value = ($0 / step).rounded() * step }), in: range)
                .frame(width: 210).accessibilityLabel(label)
            Text(unit == "%" ? "\(Int((value * 100).rounded())) %" : "\(Int(value)) \(unit)")
                .font(.system(size: 11)).monospacedDigit().foregroundStyle(.secondary)
                .frame(width: 66, alignment: .leading)
        }
    }
}

/// A list of folders or apps with add and remove, centred under its group title.
struct PathList: View {
    @Binding var paths: [String]
    let empty: String
    var apps = false
    @State private var chosen: String?

    var body: some View {
        VStack(spacing: 6) {
            VStack(spacing: 0) {
                if paths.isEmpty {
                    Text(empty).font(.system(size: 11)).foregroundStyle(.secondary).frame(height: 44)
                }
                ForEach(paths, id: \.self) { path in
                    HStack(spacing: 8) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: path)).resizable().frame(width: 18, height: 18)
                        Text((path as NSString).abbreviatingWithTildeInPath).lineLimit(1).truncationMode(.middle)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(path == chosen ? Color.accentColor : .clear)
                    .contentShape(Rectangle())
                    .onTapGesture { chosen = path }
                }
            }
            .frame(width: 440)
            .background(.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.white.opacity(0.1)))
            HStack(spacing: 8) {
                Button(apps ? "Přidat appku…" : "Přidat složku…") { add() }
                Button("Odebrat") {
                    paths.removeAll { $0 == chosen }
                    chosen = nil
                }
                .disabled(!paths.contains(chosen ?? ""))
            }
        }
    }

    private func add() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = !apps
        panel.canChooseFiles = apps
        panel.allowsMultipleSelection = true
        if apps {
            panel.allowedContentTypes = [.application]
            panel.directoryURL = URL(fileURLWithPath: "/Applications")
        }
        guard panel.runModal() == .OK else { return }
        paths += panel.urls.map(\.path).filter { !paths.contains($0) }
    }
}

extension Binding where Value == [String] {
    /// Checkbox state for "this entry is in the list", or its opposite.
    func contains(_ entry: String, inverted: Bool = false) -> Binding<Bool> {
        Binding<Bool>(get: { wrappedValue.contains(entry) != inverted }, set: { on in
            wrappedValue.removeAll { $0 == entry }
            if on != inverted { wrappedValue.append(entry) }
        })
    }
}
