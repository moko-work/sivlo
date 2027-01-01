import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: Store
    let openDrawer: () -> Void

    @State private var query = ""
    @State private var selectedTags: Set<String> = []
    @State private var editingGame: Game?
    @State private var creatingGame = false
    @State private var deletingGame: Game?

    private var allTags: [String] {
        Array(Set(store.data.games.flatMap(\.tags))).sorted()
    }

    private var filteredGames: [Game] {
        store.data.games.filter { game in
            selectedTags.isSubset(of: Set(game.tags)) &&
            (query.isEmpty ||
             game.name.localizedCaseInsensitiveContains(query) ||
             game.tags.contains { $0.localizedCaseInsensitiveContains(query) } ||
             game.accounts.contains { store.accountMatches(game: game, account: $0, query: query) })
        }
    }

    private var accountResults: [(Game, GameAccount)] {
        guard !query.isEmpty else { return [] }
        return store.data.games.flatMap { game in
            game.accounts
                .filter { store.accountMatches(game: game, account: $0, query: query) }
                .map { (game, $0) }
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Breadcrumb(items: ["ホーム"])

                    HStack(alignment: .lastTextBaseline) {
                        Text("SIVLO")
                            .font(.system(size: 13, weight: .bold))
                            .tracking(4)
                            .foregroundStyle(Palette.ink)
                        Spacer()
                        Text("\(store.data.games.count) GAMES")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.5)
                            .foregroundStyle(Palette.muted)
                    }
                    Text("ゲーム一覧")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Palette.ink)
                    Rectangle().fill(Palette.ink).frame(height: 2)

                    SearchAndTags(
                        query: $query,
                        selectedTags: $selectedTags,
                        tags: allTags,
                        placeholder: "アカウント名・ログイン情報で検索"
                    )

                    if !accountResults.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("一致したアカウント").font(.system(size: 17, weight: .semibold))
                            ForEach(accountResults, id: \.1.id) { game, account in
                                NavigationLink(value: Route.game(game.id)) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(account.name).fontWeight(.bold)
                                            Text(game.name)
                                                .font(.caption)
                                                .foregroundStyle(Palette.muted)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .foregroundStyle(Palette.muted)
                                    }
                                    .padding(16)
                                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if store.data.games.isEmpty {
                        EmptyState(
                            title: "ゲームはまだありません。",
                            message: "右下の＋から最初のゲームを作成してください。",
                            actionTitle: "ゲームを作成",
                            action: { creatingGame = true }
                        )
                    } else if filteredGames.isEmpty {
                        EmptyState(
                            title: "このタグのゲームはありません。",
                            message: ""
                        )
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 0)], spacing: 0) {
                            ForEach(Array(filteredGames.enumerated()), id: \.element.id) { index, game in
                                gameCard(game, index: index)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 16)
                .padding(.bottom, 96)
            }

            FAB(label: "ゲームを新規作成") { creatingGame = true }
                .padding(24)
        }
        .background(Palette.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                IconButton(symbol: "line.3.horizontal", color: Palette.blue, label: "メニューを開く", action: openDrawer)
            }
        }
        .sheet(isPresented: $creatingGame) {
            GameFormView(game: Game())
        }
        .sheet(item: $editingGame) { game in
            GameFormView(game: game)
        }
        .alert("ゲームを削除しますか？", isPresented: Binding(
            get: { deletingGame != nil },
            set: { if !$0 { deletingGame = nil } }
        )) {
            Button("キャンセル", role: .cancel) { deletingGame = nil }
            Button("削除する") {
                if let game = deletingGame { store.deleteGame(game.id) }
                deletingGame = nil
            }
        } message: {
            Text("ゲームと、その中のアカウントを削除します。この操作は元に戻せません。")
        }
    }

    private func gameCard(_ game: Game, index: Int) -> some View {
        NavigationLink(value: Route.game(game.id)) {
            HStack(spacing: 14) {
                Text(String(format: "%02d", index + 1))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Palette.muted)
                    .frame(width: 28, alignment: .leading)
                GameIconView(game: game, size: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                    Text("アカウント \(game.accounts.count)件 · タグ \(game.tags.count)個")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.muted)
                        .lineLimit(1)
                }
                Spacer()
                Menu {
                    Button("編集・詳細設定", systemImage: "pencil") { editingGame = game }
                    Button("削除", systemImage: "trash") { deletingGame = game }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.violet)
                        .frame(width: 36, height: 36)
                }
            }
            .padding(.vertical, 16)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.border).frame(height: 1) }
        }
        .buttonStyle(.plain)
    }
}
