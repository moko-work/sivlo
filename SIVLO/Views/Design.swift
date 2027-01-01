import SwiftUI
import UIKit

enum Palette {
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let muted = Color(uiColor: .secondaryLabel)
    static let border = Color(uiColor: .separator)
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
                .background(Color(uiColor: .secondarySystemFill), in: Circle())
                .overlay(Circle().stroke(Palette.border, lineWidth: 1))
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
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background(selected ? Color.primary : Palette.surface, in: Capsule())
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
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Palette.surface, in: Capsule())
                .overlay(Capsule().stroke(Palette.border, lineWidth: 1))

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Text("タグ").fontWeight(.semibold)
                        Image(systemName: "chevron.right")
                            .foregroundStyle(Palette.muted)
                            .rotationEffect(.degrees(expanded ? 90 : 0))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 48)
                    .background(Palette.surface, in: Capsule())
                    .overlay(Capsule().stroke(Palette.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            if expanded {
                if tags.isEmpty {
                    Text("作成されたタグはありません。")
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
        .padding(14)
        .background(Palette.surface.opacity(0.55), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.border, lineWidth: 1))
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
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Palette.muted)
                }
                Text(item)
                    .font(.subheadline.weight(index == items.count - 1 ? .bold : .medium))
                    .foregroundStyle(index == items.count - 1 ? Color.primary : Palette.muted)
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
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.primary
                    Text(String(game.name.first ?? "?"))
                        .font(.system(size: size * 0.42, weight: .bold))
                        .foregroundStyle(Color(uiColor: .systemBackground))
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28))
    }
}

struct FAB: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Palette.blue)
                .frame(width: 64, height: 64)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.border, lineWidth: 1))
                .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct EmptyState: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "plus")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Palette.muted)
                .frame(width: 76, height: 76)
                .background(Color(uiColor: .secondarySystemFill), in: RoundedRectangle(cornerRadius: 22))
            Text(title).font(.title3.bold())
            Text(message)
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Palette.border, style: StrokeStyle(lineWidth: 1, dash: [6, 5])))
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
