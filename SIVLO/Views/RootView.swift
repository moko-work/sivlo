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
                .frame(width: 300)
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
            Button("置き換える", role: .destructive) {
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
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.primary)
                    }
                }
                .frame(width: 54, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 2) {
                    Text("SIVLO")
                        .font(.caption.weight(.bold))
                        .tracking(2)
                        .foregroundStyle(Palette.muted)
                    Text(store.data.user.name)
                        .font(.title3.bold())
                        .lineLimit(1)
                }
                Spacer()
                IconButton(symbol: "xmark", color: Palette.red, label: "メニューを閉じる", action: close)
            }
            .padding(.bottom, 22)

            Divider()

            VStack(spacing: 4) {
                drawerRow(symbol: "house", title: "ホーム", color: Palette.blue, action: goHome)
                drawerRow(symbol: "slider.horizontal.3", title: "設定", color: Palette.violet, action: goSettings)
                drawerRow(symbol: "square.and.arrow.up", title: "出力", color: Palette.green, action: exportData)
                drawerRow(symbol: "square.and.arrow.down", title: "入力", color: Palette.orange, action: importData)
            }
            .padding(.vertical, 18)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("FAQ")
                        .font(.caption.weight(.bold))
                        .tracking(2)
                        .foregroundStyle(Palette.muted)
                        .padding(.top, 18)

                    faq("データはどこに保存されますか？", "このiPhone内だけに保存されます。ログイン情報はKeychainに保存されます。")
                    faq("別の端末へ移せますか？", "「出力」でJSONファイルを保存し、移行先で「入力」から読み込んでください。")
                    faq("タグで絞り込むには？", "検索バーの横にあるタグボタンを開き、タグを選んでください。もう一度押すと解除されます。")
                    faq("出力ファイルの注意点は？", "ログイン情報も含まれます。共有先と保存場所に注意してください。")
                }
            }

            Text("SIVLO\nVERSION 1.0.0")
                .font(.caption2.weight(.semibold))
                .tracking(1.5)
                .foregroundStyle(Palette.muted)
                .padding(.top, 16)
        }
        .padding(22)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(uiColor: .systemBackground))
        .shadow(color: .black.opacity(0.18), radius: 24, x: 8)
        .gesture(DragGesture().onEnded { value in
            if value.translation.width < -60 { close() }
        })
    }

    private func drawerRow(symbol: String, title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 38, height: 38)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
                Text(title).fontWeight(.semibold)
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func faq(_ question: String, _ answer: String) -> some View {
        DisclosureGroup {
            Text(answer)
                .font(.subheadline)
                .foregroundStyle(Palette.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        } label: {
            Text(question)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.primary)
        }
        .tint(Palette.blue)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) { Divider() }
    }
}
