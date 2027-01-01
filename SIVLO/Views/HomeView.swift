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
                VStack(alignment: .leading, spacing: 22) {
                    Breadcrumb(items: ["ホーム"])

                    HStack(alignment: .bottom, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("HOME / GAMES")
                                .font(.caption.weight(.bold))
                                .tracking(2)
                                .foregroundStyle(Palette.muted)
                            Text("SIVLO")
                                .font(.system(size: 40, weight: .bold))
                            Text("すべてをひとつの場所に。複数のゲームアカウントを、シンプルに、スマートに管理します。")
                                .foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        stat(value: store.data.games.count, label: "ゲーム")
                        stat(value: store.data.games.reduce(0) { $0 + $1.accounts.count }, label: "アカウント")
                    }

                    SearchAndTags(
                        query: $query,
                        selectedTags: $selectedTags,
                        tags: allTags,
                        placeholder: "ゲーム名・アカウント名・ログイン情報で検索"
                    )

                    if !accountResults.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("一致したアカウント").font(.title3.bold())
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
                                        Image(systemName: "arrow.right")
                                            .foregroundStyle(Palette.muted)
                                    }
                                    .padding(16)
                                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if store.data.games.isEmpty {
                        EmptyState(
                            title: "まだゲームがありません",
                            message: "右下の追加ボタンから、最初のゲームを作成してください。ゲーム名だけ入力すれば始められます。"
                        )
                    } else if filteredGames.isEmpty {
                        EmptyState(
                            title: "一致するゲームがありません",
                            message: "検索文字やタグの絞り込みを変更してください。"
                        )
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 14)], spacing: 14) {
                            ForEach(filteredGames) { game in
                                gameCard(game)
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }

            FAB(label: "ゲームを新規作成") { creatingGame = true }
                .padding(22)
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

    private func stat(value: Int, label: String) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("\(value)")
                .font(.title.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.muted)
        }
    }

    private func gameCard(_ game: Game) -> some View {
        NavigationLink(value: Route.game(game.id)) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    GameIconView(game: game)
                    Spacer()
                    Menu {
                        Button("詳細設定を編集", systemImage: "pencil") { editingGame = game }
                        Button("ゲームを削除", systemImage: "trash") { deletingGame = game }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Palette.violet)
                            .frame(width: 36, height: 36)
                            .background(Color(uiColor: .secondarySystemFill), in: Circle())
                            .overlay(Circle().stroke(Palette.border, lineWidth: 1))
                    }
                }

                Text(game.name)
                    .font(.title3.bold())
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                if !game.tags.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(Array(game.tags.prefix(4)), id: \.self) { TagChip(title: $0) }
                        if game.tags.count > 4 { TagChip(title: "+\(game.tags.count - 4)") }
                    }
                }

                Spacer(minLength: 4)

                VStack(spacing: 6) {
                    metaRow(label: "タグ", value: "\(game.tags.count)個")
                    metaRow(label: "アカウント", value: "\(game.accounts.count)件")
                }
                .padding(.top, 12)
                .overlay(alignment: .top) { Divider() }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 210, alignment: .topLeading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Palette.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func metaRow(label: String, value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Palette.muted)
            Spacer()
            Text(value).fontWeight(.bold).monospacedDigit()
        }
        .font(.subheadline)
    }
}
