import PhotosUI
import SwiftUI
import UIKit

struct ProgressDock: View {
    let percent: Int

    var body: some View {
        HStack(spacing: 14) {
            Text("必須項目").font(.subheadline.weight(.bold))
            ProgressView(value: Double(percent), total: 100)
                .tint(Palette.blue)
            Text("\(percent)%")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .frame(width: 48, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Divider() }
    }
}

struct FieldLabel: View {
    let title: String
    var note: String?

    var body: some View {
        HStack {
            Text(title).font(.subheadline.weight(.bold))
            Spacer()
            if let note {
                Text(note).font(.caption).foregroundStyle(Palette.muted)
            }
        }
    }
}

struct GameFormView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Game
    @State private var newTag = ""
    @State private var photo: PhotosPickerItem?
    @State private var confirming = false
    private let isNew: Bool

    init(game: Game) {
        _draft = State(initialValue: game)
        isNew = game.name.isEmpty && game.accounts.isEmpty
    }

    private var percent: Int {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 100
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section {
                        HStack(spacing: 18) {
                            GameIconView(game: draft, size: 80)
                            VStack(alignment: .leading, spacing: 10) {
                                PhotosPicker(selection: $photo, matching: .images) {
                                    Label("画像を選ぶ", systemImage: "photo")
                                }
                                if draft.iconData != nil {
                                    Button("画像を外す", role: .destructive) { draft.iconData = nil }
                                }
                            }
                        }
                        Text("未設定の場合はゲーム名の頭文字を表示します。")
                            .font(.caption)
                            .foregroundStyle(Palette.muted)
                    } header: {
                        FieldLabel(title: "ゲームアイコン", note: "任意")
                    }

                    Section {
                        TextField("例：ゲーム名", text: $draft.name)
                    } header: {
                        FieldLabel(title: "ゲーム名", note: "必須")
                    }

                    Section {
                        HStack {
                            TextField("例：おはじき", text: $newTag)
                                .onSubmit(addTag)
                            Button("追加", action: addTag)
                                .disabled(newTag.trimmingCharacters(in: .whitespaces).isEmpty || draft.tags.count >= 30)
                        }
                        if draft.tags.isEmpty {
                            Text("タグはまだありません。").foregroundStyle(Palette.muted)
                        } else {
                            FlowLayout(spacing: 8) {
                                ForEach(draft.tags, id: \.self) { tag in
                                    TagChip(title: tag, selected: true) {
                                        draft.tags.removeAll { $0 == tag }
                                    }
                                }
                            }
                            Text("タグをタップすると削除します。")
                                .font(.caption)
                                .foregroundStyle(Palette.muted)
                        }
                    } header: {
                        FieldLabel(title: "タグ", note: "任意・\(draft.tags.count)/30")
                    }

                    Section {
                        ForEach($draft.loginFields) { $field in
                            HStack {
                                TextField("例：メールアドレス", text: $field.label)
                                IconButton(symbol: "xmark", color: Palette.red, size: 32, label: "ログイン項目を削除") {
                                    draft.loginFields.removeAll { $0.id == field.id }
                                }
                                .disabled(draft.loginFields.count <= 1)
                            }
                        }
                        Button {
                            draft.loginFields.append(LoginField(label: ""))
                        } label: {
                            Label("ログイン項目を追加", systemImage: "plus")
                        }
                        .disabled(draft.loginFields.count >= 5)
                    } header: {
                        FieldLabel(title: "ログイン情報の形式", note: "任意・\(draft.loginFields.count)/5")
                    }
                }

                ProgressDock(percent: percent)
            }
            .navigationTitle(isNew ? "ゲームを新規作成" : "ゲームの詳細設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("確認へ進む") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        draft.loginFields = draft.loginFields
                            .map { LoginField(id: $0.id, label: $0.label.trimmingCharacters(in: .whitespacesAndNewlines)) }
                            .filter { !$0.label.isEmpty }
                        if draft.loginFields.isEmpty {
                            draft.loginFields = [LoginField(label: "メールアドレス")]
                        }
                        confirming = true
                    }
                    .disabled(percent == 0)
                }
            }
            .onChange(of: photo) { item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) {
                        draft.iconData = resizedImageData(data)
                    }
                }
            }
            .alert("入力内容の確認", isPresented: $confirming) {
                Button("戻って修正", role: .cancel) {}
                Button(isNew ? "作成する" : "保存する") {
                    store.upsertGame(draft)
                    dismiss()
                }
            } message: {
                Text("""
                ゲーム名：\(draft.name)
                アイコン：\(draft.iconData == nil ? "頭文字" : "画像を設定")
                タグ：\(draft.tags.isEmpty ? "なし" : draft.tags.joined(separator: "、"))
                ログイン形式：\(draft.loginFields.map(\.label).joined(separator: " / "))
                """)
            }
        }
    }

    private func addTag() {
        let tag = newTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !tag.isEmpty, !draft.tags.contains(tag), draft.tags.count < 30 else { return }
        draft.tags.append(tag)
        newTag = ""
    }
}

struct AccountFormView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let game: Game
    @State private var draft: GameAccount
    @State private var values: [UUID: String]
    @State private var visibleSecrets: Set<UUID> = []
    @State private var confirming = false
    private let isNew: Bool

    init(game: Game, account: GameAccount, values: [UUID: String]) {
        self.game = game
        _draft = State(initialValue: account)
        _values = State(initialValue: values)
        isNew = account.name.isEmpty
    }

    private var percent: Int {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 100
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section {
                        TextField("例：サブアカウント1", text: $draft.name)
                    } header: {
                        FieldLabel(title: "アカウント名", note: "必須")
                    }

                    Section {
                        ForEach(game.loginFields) { field in
                            HStack(spacing: 10) {
                                if field.isSecret && !visibleSecrets.contains(field.id) {
                                    SecureField(field.label, text: binding(for: field.id))
                                } else {
                                    TextField(field.label, text: binding(for: field.id))
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                }
                                if field.isSecret {
                                    IconButton(
                                        symbol: visibleSecrets.contains(field.id) ? "eye" : "eye.slash",
                                        color: Palette.blue,
                                        size: 34,
                                        label: visibleSecrets.contains(field.id) ? "非表示にする" : "表示する"
                                    ) {
                                        if visibleSecrets.contains(field.id) {
                                            visibleSecrets.remove(field.id)
                                        } else {
                                            visibleSecrets.insert(field.id)
                                        }
                                    }
                                }
                            }
                        }
                    } header: {
                        FieldLabel(title: "ログイン情報", note: "任意")
                    }

                    Section {
                        TextEditor(text: $draft.notes)
                            .frame(minHeight: 110)
                    } header: {
                        FieldLabel(title: "備考", note: "任意")
                    } footer: {
                        Text("所持キャラ、厳選の進捗、育成状況などを記録できます。")
                    }

                    Section {
                        if game.tags.isEmpty {
                            Text("このゲームにはタグがありません。").foregroundStyle(Palette.muted)
                        } else {
                            FlowLayout(spacing: 8) {
                                ForEach(game.tags, id: \.self) { tag in
                                    TagChip(title: tag, selected: draft.tags.contains(tag)) {
                                        if draft.tags.contains(tag) {
                                            draft.tags.removeAll { $0 == tag }
                                        } else {
                                            draft.tags.append(tag)
                                        }
                                    }
                                }
                            }
                        }
                    } header: {
                        FieldLabel(title: "タグ付け", note: "任意")
                    }
                }

                ProgressDock(percent: percent)
            }
            .navigationTitle(isNew ? "アカウントを追加" : "アカウントを編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("確認へ進む") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        confirming = true
                    }
                    .disabled(percent == 0)
                }
            }
            .alert("入力内容の確認", isPresented: $confirming) {
                Button("戻って修正", role: .cancel) {}
                Button(isNew ? "追加する" : "保存する") {
                    store.upsertAccount(gameID: game.id, account: draft, accountValues: values)
                    dismiss()
                }
            } message: {
                Text(confirmationText)
            }
        }
    }

    private func binding(for id: UUID) -> Binding<String> {
        Binding(
            get: { values[id] ?? "" },
            set: { values[id] = $0 }
        )
    }

    private var confirmationText: String {
        var lines = ["アカウント名：\(draft.name)"]
        for field in game.loginFields {
            let value = values[field.id] ?? ""
            lines.append("\(field.label)：\(value.isEmpty ? "未入力" : (field.isSecret ? "入力済み（非表示）" : value))")
        }
        lines.append("タグ：\(draft.tags.isEmpty ? "なし" : draft.tags.joined(separator: "、"))")
        lines.append("備考：\(draft.notes.isEmpty ? "なし" : draft.notes)")
        return lines.joined(separator: "\n")
    }
}

func resizedImageData(_ data: Data) -> Data? {
    guard let image = UIImage(data: data) else { return nil }
    let maxSide: CGFloat = 512
    let scale = min(1, maxSide / max(image.size.width, image.size.height))
    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    let renderer = UIGraphicsImageRenderer(size: size)
    let resized = renderer.image { _ in
        image.draw(in: CGRect(origin: .zero, size: size))
    }
    return resized.pngData()
}
