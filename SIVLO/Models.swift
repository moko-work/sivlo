import Foundation

struct LoginField: Codable, Identifiable, Hashable {
    var id = UUID()
    var label: String
    var isSecret: Bool {
        label.localizedCaseInsensitiveContains("パスワード") ||
        label.localizedCaseInsensitiveContains("password") ||
        label.localizedCaseInsensitiveContains("pin") ||
        label.localizedCaseInsensitiveContains("秘密") ||
        label.localizedCaseInsensitiveContains("暗証")
    }
}

struct GameAccount: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var favorite = false
    var tags: [String] = []
    var notes = ""
    var updatedAt = Date()
}

struct Game: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var iconData: Data?
    var tags: [String] = []
    var loginFields: [LoginField] = [
        LoginField(label: "メールアドレス"),
        LoginField(label: "パスワード")
    ]
    var accounts: [GameAccount] = []
    var updatedAt = Date()
}

struct UserProfile: Codable, Hashable {
    var name = "ユーザー"
    var iconData: Data?
}

struct AppData: Codable {
    var user = UserProfile()
    var games: [Game] = []
}

struct ExportData: Codable {
    var version = 1
    var user: UserProfile
    var games: [Game]
    var values: [String: [String: String]]
}

extension Date {
    var sivloText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy MM/dd HH:mm"
        return formatter.string(from: self)
    }
}
