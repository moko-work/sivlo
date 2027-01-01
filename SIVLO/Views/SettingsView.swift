import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    let openDrawer: () -> Void

    @State private var photo: PhotosPickerItem?
    @State private var exportURL: URL?
    @State private var importing = false
    @State private var pendingImport: URL?
    @State private var deletingAll = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Breadcrumb(items: ["ホーム", "設定"])

                Text("SETTINGS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(3)
                    .foregroundStyle(Palette.muted)
                Text("設定")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Palette.ink)
                Rectangle().fill(Palette.ink).frame(height: 2)

                VStack(spacing: 0) {
                    settingRow(symbol: "person", color: Palette.blue, title: "ユーザー名") {
                        TextField("ユーザー名", text: Binding(
                            get: { store.data.user.name },
                            set: { store.data.user.name = $0; store.save() }
                        ))
                        .multilineTextAlignment(.trailing)
                    }
                    divider
                    settingRow(symbol: "photo", color: Palette.violet, title: "ユーザーアイコン") {
                        PhotosPicker(selection: $photo, matching: .images) {
                            Text("画像を選ぶ")
                        }
                    }
                    if store.data.user.iconData != nil {
                        divider
                        settingRow(symbol: "photo.badge.minus", color: Palette.red, title: "アイコンを外す") {
                            Button("外す") {
                                store.data.user.iconData = nil
                                store.save()
                            }
                        }
                    }
                    divider
                    settingRow(symbol: "square.and.arrow.up", color: Palette.green, title: "出力") {
                        Button("JSONを出力") {
                            do { exportURL = try store.exportURL() }
                            catch { message = "出力できませんでした。" }
                        }
                    }
                    divider
                    settingRow(symbol: "square.and.arrow.down", color: Palette.orange, title: "入力") {
                        Button("JSONを入力") { importing = true }
                    }
                    divider
                    settingRow(symbol: "lock.shield", color: Palette.teal, title: "保存場所") {
                        Text("このiPhone内")
                            .foregroundStyle(Palette.muted)
                    }
                    divider
                    settingRow(symbol: "info.circle", color: Palette.blue, title: "バージョン") {
                        Text("1.0.0")
                            .foregroundStyle(Palette.muted)
                            .monospacedDigit()
                    }
                    divider
                    settingRow(symbol: "chevron.left.forwardslash.chevron.right", color: Palette.violet, title: "リポジトリ") {
                        Link("開く", destination: URL(string: "https://github.com/moko-work/sivlo")!)
                    }
                    divider
                    settingRow(symbol: "trash", color: Palette.red, title: "全データを削除") {
                        Button("削除") { deletingAll = true }
                    }
                }
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Palette.border, lineWidth: 1))

                Text("ログイン情報はKeychainに保存されます。出力ファイルにはログイン情報も含まれるため、共有先と保存場所に注意してください。")
                    .font(.subheadline)
                    .foregroundStyle(Palette.muted)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Palette.border, lineWidth: 1))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 16)
        }
        .background(Palette.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                IconButton(symbol: "line.3.horizontal", color: Palette.blue, label: "メニューを開く", action: openDrawer)
            }
        }
        .onChange(of: photo) { item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    store.data.user.iconData = resizedImageData(data)
                    store.save()
                }
            }
        }
        .sheet(item: $exportURL) { url in ShareSheet(items: [url]) }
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
                    message = "データを入力しました。"
                } catch {
                    message = "読み込めないファイルです。"
                }
                pendingImport = nil
            }
        } message: {
            Text("現在のデータを、ファイル内のデータへ置き換えます。")
        }
        .alert("全データを削除しますか？", isPresented: $deletingAll) {
            Button("キャンセル", role: .cancel) {}
            Button("削除する") {
                store.deleteAll()
                message = "全データを削除しました。"
            }
        } message: {
            Text("ゲームとアカウントをすべて削除し、空状態にします。この操作は元に戻せません。")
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

    private var divider: some View {
        Divider().padding(.leading, 70)
    }

    private func settingRow<Content: View>(
        symbol: String,
        color: Color,
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.primary)
                .frame(width: 38, height: 38)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.border, lineWidth: 1))
            Text(title).font(.system(size: 14)).foregroundStyle(Palette.ink)
            Spacer()
            content()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 62)
    }
}
