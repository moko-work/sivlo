import SwiftUI
import UniformTypeIdentifiers

enum Route: Hashable {
    case game(UUID)
    case settings
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @State private var path: [Route] = []
    @State private var drawerOpen = false
    @State private var exportURL: URL?
    @State private var importing = false
    @State private var pendingImport: URL?
    @State private var message: String?

    var body: some View {
        ZStack(alignment: .leading) {
            NavigationStack(path: $path) {
                HomeView(openDrawer: { withAnimation { drawerOpen = true } })
                    .navigationDestination(for: Route.self) { route in
                        switch route {
                        case .game(let id):
                            GameView(gameID: id, openDrawer: { withAnimation { drawerOpen = true } })
                        case .settings:
                            SettingsView(openDrawer: { withAnimation { drawerOpen = true } })
                        }
                    }
            }

            if drawerOpen {
                Color.black.opacity(0.42)
                    .ignoresSafeArea()
                    .onTapGesture { withAnimation { drawerOpen = false } }

                DrawerView(
                    close: { withAnimation { drawerOpen = false } },
                    goHome: {
                        path = []
                        withAnimation { drawerOpen = false }
                    },
                    goSettings: {
                        path = [.settings]
                        withAnimation { drawerOpen = false }
                    },
                    exportData: {
                        withAnimation { drawerOpen = false }
                        do { exportURL = try store.exportURL() }
                        catch { message = "出力できませんでした。" }
                    },
                    importData: {
                        withAnimation { drawerOpen = false }
                        importing = true
                    }
                )
                .frame(width: 248)
                .transition(.move(edge: .leading))
            }
        }
        .sheet(item: $exportURL) { url in
            ShareSheet(items: [url])
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result { pendingImport = url }
        }
        .alert("データを入力しますか？", isPresented: Binding(
            get: { pendingImport != nil },
            set: { if !$0 { pendingImport = nil } }
        )) {
            Button("キャンセル", role: .cancel) { pendingImport = nil }
            Button("置き換える") {
                guard let url = pendingImport else { return }
                do {
                    try store.importData(from: url)
                    path = []
                    message = "データを入力しました。"
                } catch {
                    message = "読み込めないファイルです。"
                }
                pendingImport = nil
            }
        } message: {
            Text("現在のデータを、ファイル内のデータへ置き換えます。")
        }
        .alert("SIVLO", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}

struct DrawerView: View {
    @EnvironmentObject private var store: Store
    let close: () -> Void
    let goHome: () -> Void
    let goSettings: () -> Void
    let exportData: () -> Void
    let importData: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                Group {
                    if let data = store.data.user.iconData, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: "person.fill")
                            .font(.title3)
                            .foregroundStyle(Palette.ink)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Palette.head)
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text(store.data.user.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Spacer()
                IconButton(symbol: "xmark", color: Palette.red, label: "メニューを閉じる", action: close)
            }
            .padding(.bottom, 20)

            VStack(spacing: 8) {
                drawerRow(symbol: "house", title: "ホーム", color: Palette.blue, action: goHome)
                drawerRow(symbol: "slider.horizontal.3", title: "設定", color: Palette.violet, action: goSettings)
                drawerRow(symbol: "square.and.arrow.up", title: "出力（バックアップ）", color: Palette.green, action: exportData)
                drawerRow(symbol: "square.and.arrow.down", title: "入力（復元）", color: Palette.orange, action: importData)
            }
            .padding(.bottom, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("FAQ")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .padding(.top, 24)
                        .padding(.bottom, 4)

                    faq("データはどこに保存されますか？", "このiPhone内だけに保存されます。ログイン情報はKeychainに保存されます。")
                    faq("別の端末へ移せますか？", "「出力」でJSONファイルを保存し、移行先で「入力」から読み込んでください。")
                    faq("タグで絞り込むには？", "検索バーの横にあるタグボタンを開き、タグを選んでください。もう一度押すと解除されます。")
                    faq("出力ファイルの注意点は？", "ログイン情報も含まれます。共有先と保存場所に注意してください。")
                }
            }


        }
        .padding(.horizontal, 18)
        .padding(.vertical, 24)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.ink)
        .overlay(alignment: .trailing) { Rectangle().fill(Palette.border).frame(width: 1) }
        .shadow(color: .black.opacity(0.18), radius: 24, x: 8)
        .gesture(DragGesture().onEnded { value in
            if value.translation.width < -60 { close() }
        })
    }

    private func drawerRow(symbol: String, title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.45))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.16)).frame(height: 1) }
        }
        .buttonStyle(.plain)
    }

    private func faq(_ question: String, _ answer: String) -> some View {
        DisclosureGroup {
            Text(answer)
                .font(.system(size: 13))
                .foregroundStyle(Color.white.opacity(0.65))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        } label: {
            Text(question)
                .font(.system(size: 13))
                .foregroundStyle(.white)
        }
        .tint(.white)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Divider() }
    }
}
