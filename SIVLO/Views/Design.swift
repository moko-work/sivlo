import SwiftUI
import UIKit

enum Palette {
    static let background = Color(red: 0.957, green: 0.957, blue: 0.957)
    static let surface = Color.white
    static let ink = Color(red: 0.094, green: 0.094, blue: 0.094)
    static let muted = Color(red: 0.420, green: 0.420, blue: 0.420)
    static let border = Color(red: 0.863, green: 0.863, blue: 0.863)
    static let head = Color(red: 0.902, green: 0.902, blue: 0.902)
    static let blue = Color(red: 0.15, green: 0.39, blue: 0.92)
    static let violet = Color(red: 0.49, green: 0.23, blue: 0.93)
    static let green = Color(red: 0.08, green: 0.50, blue: 0.24)
    static let orange = Color(red: 0.76, green: 0.25, blue: 0.05)
    static let amber = Color(red: 0.71, green: 0.33, blue: 0.04)
    static let teal = Color(red: 0.06, green: 0.46, blue: 0.43)
    static let red = Color(red: 0.86, green: 0.15, blue: 0.15)
}

struct IconButton: View {
    let symbol: String
    var color: Color = Palette.blue
    var filled = false
    var size: CGFloat = 36
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: size, height: size)
                .foregroundStyle(color)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct TagChip: View {
    let title: String
    var selected = false
    var action: (() -> Void)?

    var body: some View {
        let content = Text(title)
            .font(.system(size: 12))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 2)
            .foregroundStyle(selected ? Color.white : Palette.ink)
            .background(selected ? Palette.ink : Palette.surface, in: Capsule())
            .overlay(Capsule().stroke(Palette.border, lineWidth: 1))
        if let action {
            Button(action: action) { content }.buttonStyle(.plain)
        } else {
            content
        }
    }
}

struct SearchAndTags: View {
    @Binding var query: String
    @Binding var selectedTags: Set<String>
    let tags: [String]
    let placeholder: String
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Palette.muted)
                    TextField(placeholder, text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        IconButton(symbol: "xmark", color: Palette.red, size: 28, label: "検索を消す") {
                            query = ""
                        }
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 42)
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.border, lineWidth: 1))

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(expanded ? Color.white : Palette.ink)
                        .frame(width: 42, height: 42)
                        .background(expanded ? Palette.ink : Palette.surface, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(expanded ? Palette.ink : Palette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            if expanded {
                if tags.isEmpty {
                    Text("タグはまだありません")
                        .font(.subheadline)
                        .foregroundStyle(Palette.muted)
                } else {
                    FlowLayout(spacing: 8) {
                        ForEach(tags, id: \.self) { tag in
                            TagChip(title: tag, selected: selectedTags.contains(tag)) {
                                if selectedTags.contains(tag) {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            }
                        }
                    }
                }
            }
        }

    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

struct Breadcrumb: View {
    let items: [String]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                if index > 0 {
                    Text("/")
                        .foregroundStyle(Palette.muted)
                }
                Text(item)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.muted)
                    .lineLimit(1)
            }
            Spacer()
        }
    }
}

struct GameIconView: View {
    let game: Game
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let data = game.iconData, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill().saturation(0)
            } else {
                ZStack {
                    Palette.head
                    Text(String(game.name.first ?? "?"))
                        .font(.system(size: size * 0.42, weight: .bold))
                        .foregroundStyle(Palette.ink)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct FAB: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(Palette.ink, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct EmptyState: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .foregroundStyle(Palette.muted)
            Text(message)
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Palette.ink, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.top, 8)
            }
        }
        .font(.system(size: 14))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 72)
        .padding(.horizontal, 16)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
