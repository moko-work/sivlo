import SwiftUI
import UIKit

struct GameView: View {
    @EnvironmentObject private var store: Store
    let gameID: UUID
    let openDrawer: () -> Void

    @State private var query = ""
    @State private var selectedTags: Set<String> = []
    @State private var expandedID: UUID?
    @State private var creatingAccount = false
    @State private var editingAccount: GameAccount?
    @State private var taggingAccount: GameAccount?
    @State private var deletingAccount: GameAccount?
    @State private var shareText: String?
    @State private var visibleSecrets: Set<UUID> = []

    private var game: Game? { store.game(gameID) }

    var body: some View {
        Group {
            if let game {
                content(game)
            } else {
                EmptyState(title: "ゲームが見つかりません", message: "ホームへ戻ってください。")
                    .padding(20)
            }
        }
        .background(Palette.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                IconButton(symbol: "line.3.horizontal", color: Palette.blue, label: "メニューを開く", action: openDrawer)
            }
        }
    }

    private func content(_ game: Game) -> some View {
        let accounts = game.accounts.filter { account in
            selectedTags.isSubset(of: Set(account.tags)) &&
            store.accountMatches(game: game, account: account, query: query)
        }

        return ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Breadcrumb(items: ["ホーム", game.name])

                    HStack(alignment: .top, spacing: 16) {
                        GameIconView(game: game, size: 64)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("GAME / ACCOUNTS")
                                .font(.caption.weight(.bold))
                                .tracking(2)
                                .foregroundStyle(Palette.muted)
                            Text(game.name)
                                .font(.system(size: 32, weight: .bold))
                            Text("ログイン形式：\(game.loginFields.map(\.label).joined(separator: " / "))")
                                .font(.subheadline)
                                .foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("\(game.accounts.count)").font(.title.bold()).monospacedDigit()
                            Text("アカウント").font(.caption.weight(.semibold)).foregroundStyle(Palette.muted)
                        }
                    }

                    if !game.tags.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(game.tags, id: \.self) { TagChip(title: $0) }
                        }
                    }

                    SearchAndTags(
                        query: $query,
                        selectedTags: $selectedTags,
                        tags: game.tags,
                        placeholder: "アカウント名・ログイン情報・備考で検索"
                    )

                    if game.accounts.isEmpty {
                        EmptyState(
                            title: "まだアカウントがありません",
                            message: "右下の追加ボタンからアカウントを追加してください。"
                        )
                    } else if accounts.isEmpty {
                        EmptyState(
                            title: "一致するアカウントがありません",
                            message: "検索文字やタグの絞り込みを変更してください。"
                        )
                    } else {
                        accountTable(game: game, accounts: accounts)
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }

            FAB(label: "アカウントを追加") { creatingAccount = true }
                .padding(22)
        }
        .sheet(isPresented: $creatingAccount) {
            AccountFormView(game: game, account: GameAccount(), values: [:])
        }
        .sheet(item: $editingAccount) { account in
            AccountFormView(game: game, account: account, values: store.values[account.id] ?? [:])
        }
        .sheet(item: $taggingAccount) { account in
            AccountTagView(game: game, account: account)
                .presentationDetents([.medium])
        }
        .sheet(item: $shareText) { text in
            ShareSheet(items: [text])
        }
        .alert("アカウントを削除しますか？", isPresented: Binding(
            get: { deletingAccount != nil },
            set: { if !$0 { deletingAccount = nil } }
        )) {
            Button("キャンセル", role: .cancel) { deletingAccount = nil }
            Button("削除する") {
                if let account = deletingAccount {
                    store.deleteAccount(gameID: game.id, accountID: account.id)
                }
                deletingAccount = nil
            }
        } message: {
            Text("この操作は元に戻せません。")
        }
    }

    private func accountTable(game: Game, accounts: [GameAccount]) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("アカウント名").frame(maxWidth: .infinity, alignment: .leading)
                Text("タグ").frame(width: 76, alignment: .leading)
                Text("最終更新日").frame(width: 82, alignment: .trailing)
                Text("操作").frame(width: 132, alignment: .trailing)
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.primary)

            ForEach(accounts) { account in
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Button {
                            withAnimation { expandedID = expandedID == account.id ? nil : account.id }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.name)
                                    .fontWeight(.bold)
                                    .multilineTextAlignment(.leading)
                                Text(expandedID == account.id ? "詳細を閉じる" : "詳細を表示")
                                    .font(.caption)
                                    .foregroundStyle(Palette.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Group {
                            if account.tags.isEmpty {
                                Text("なし").foregroundStyle(Palette.muted)
                            } else {
                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(Array(account.tags.prefix(2)), id: \.self) { TagChip(title: $0) }
                                    if account.tags.count > 2 {
                                        Text("+\(account.tags.count - 2)")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Palette.muted)
                                    }
                                }
                            }
                        }
                        .frame(width: 76, alignment: .leading)

                        Text(account.updatedAt.sivloText)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Palette.muted)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 82, alignment: .trailing)

                        HStack(spacing: 2) {
                            IconButton(
                                symbol: account.favorite ? "star.fill" : "star",
                                color: Palette.amber,
                                filled: account.favorite,
                                size: 32,
                                label: "お気に入り"
                            ) {
                                store.toggleFavorite(gameID: game.id, accountID: account.id)
                            }
                            IconButton(symbol: "tag", color: Palette.teal, size: 32, label: "タグを編集") {
                                taggingAccount = account
                            }
                            IconButton(symbol: "square.and.arrow.up", color: Palette.blue, size: 32, label: "共有") {
                                shareText = shareText(game: game, account: account)
                            }
                            Menu {
                                Button("編集", systemImage: "pencil") { editingAccount = account }
                                Button("削除", systemImage: "trash") { deletingAccount = account }
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Palette.violet)
                                    .frame(width: 32, height: 32)
                                    .background(Color(uiColor: .secondarySystemFill), in: Circle())
                                    .overlay(Circle().stroke(Palette.border, lineWidth: 1))
                            }
                        }
                        .frame(width: 132, alignment: .trailing)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)

                    if expandedID == account.id {
                        detail(game: game, account: account)
                    }
                }
                .background(Palette.surface)
                if account.id != accounts.last?.id { Divider() }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.border, lineWidth: 1))
    }

    private func detail(game: Game, account: GameAccount) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(game.loginFields) { field in
                let value = store.values[account.id]?[field.id] ?? ""
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(field.label)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Palette.muted)
                        Text(value.isEmpty ? "未入力" : (field.isSecret && !visibleSecrets.contains(field.id) ? "••••••••" : value))
                            .fontWeight(.semibold)
                            .textSelection(.enabled)
                    }
                    Spacer()
                    if field.isSecret && !value.isEmpty {
                        IconButton(
                            symbol: visibleSecrets.contains(field.id) ? "eye" : "eye.slash",
                            color: Palette.blue,
                            size: 32,
                            label: visibleSecrets.contains(field.id) ? "非表示にする" : "表示する"
                        ) {
                            if visibleSecrets.contains(field.id) {
                                visibleSecrets.remove(field.id)
                            } else {
                                visibleSecrets.insert(field.id)
                            }
                        }
                    }
                    if !value.isEmpty {
                        IconButton(symbol: "doc.on.doc", color: Palette.green, size: 32, label: "コピー") {
                            UIPasteboard.general.string = value
                        }
                    }
                }
                .padding(14)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
            }

            if !account.notes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("備考").font(.caption.weight(.bold)).foregroundStyle(Palette.muted)
                    Text(account.notes)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
            }
        }
        .padding(14)
        .background(Palette.background)
    }

    private func shareText(game: Game, account: GameAccount) -> String {
        var lines = ["\(game.name) / \(account.name)"]
        if !account.tags.isEmpty { lines.append("タグ: \(account.tags.joined(separator: ", "))") }
        for field in game.loginFields where !field.isSecret {
            if let value = store.values[account.id]?[field.id], !value.isEmpty {
                lines.append("\(field.label): \(value)")
            }
        }
        if !account.notes.isEmpty { lines.append("備考: \(account.notes)") }
        return lines.joined(separator: "\n")
    }
}

extension String: Identifiable {
    public var id: String { self }
}

struct AccountTagView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let game: Game
    let account: GameAccount
    @State private var selected: Set<String> = []

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                if game.tags.isEmpty {
                    Text("このゲームにはタグがありません。ホームのゲームメニューから詳細設定を開き、タグを追加してください。")
                        .foregroundStyle(Palette.muted)
                } else {
                    FlowLayout(spacing: 8) {
                        ForEach(game.tags, id: \.self) { tag in
                            TagChip(title: tag, selected: selected.contains(tag)) {
                                if selected.contains(tag) { selected.remove(tag) } else { selected.insert(tag) }
                            }
                        }
                    }
                }
                Spacer()
            }
            .padding(22)
            .navigationTitle("\(account.name)のタグ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") {
                        store.setAccountTags(gameID: game.id, accountID: account.id, tags: Array(selected))
                        dismiss()
                    }
                }
            }
            .onAppear { selected = Set(account.tags) }
        }
    }
}
