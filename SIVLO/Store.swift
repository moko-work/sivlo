import Foundation
import Security

@MainActor
final class Store: ObservableObject {
    @Published var data = AppData()
    @Published var values: [UUID: [UUID: String]] = [:]

    private let fileURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("sivlo.json")
    }()

    init() { load() }

    func load() {
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder.sivlo.decode(AppData.self, from: raw) {
            data = decoded
        }
        values = Keychain.loadValues()
    }

    func save() {
        if let raw = try? JSONEncoder.sivlo.encode(data) {
            try? raw.write(to: fileURL, options: [.atomic, .completeFileProtection])
        }
        Keychain.saveValues(values)
    }

    func game(_ id: UUID) -> Game? { data.games.first { $0.id == id } }

    func upsertGame(_ game: Game) {
        var game = game
        game.accounts = game.accounts.map { account in
            var account = account
            account.tags = account.tags.filter { game.tags.contains($0) }
            return account
        }
        game.updatedAt = Date()
        if let index = data.games.firstIndex(where: { $0.id == game.id }) {
            data.games[index] = game
        } else {
            data.games.append(game)
        }
        save()
    }

    func deleteGame(_ id: UUID) {
        if let game = game(id) {
            game.accounts.forEach { values[$0.id] = nil }
        }
        data.games.removeAll { $0.id == id }
        save()
    }

    func upsertAccount(gameID: UUID, account: GameAccount, accountValues: [UUID: String]) {
        guard let gameIndex = data.games.firstIndex(where: { $0.id == gameID }) else { return }
        var account = account
        account.updatedAt = Date()
        if let index = data.games[gameIndex].accounts.firstIndex(where: { $0.id == account.id }) {
            data.games[gameIndex].accounts[index] = account
        } else {
            data.games[gameIndex].accounts.append(account)
        }
        data.games[gameIndex].updatedAt = Date()
        values[account.id] = accountValues
        save()
    }

    func deleteAccount(gameID: UUID, accountID: UUID) {
        guard let gameIndex = data.games.firstIndex(where: { $0.id == gameID }) else { return }
        data.games[gameIndex].accounts.removeAll { $0.id == accountID }
        values[accountID] = nil
        save()
    }

    func toggleFavorite(gameID: UUID, accountID: UUID) {
        guard let gameIndex = data.games.firstIndex(where: { $0.id == gameID }),
              let accountIndex = data.games[gameIndex].accounts.firstIndex(where: { $0.id == accountID }) else { return }
        data.games[gameIndex].accounts[accountIndex].favorite.toggle()
        save()
    }

    func setAccountTags(gameID: UUID, accountID: UUID, tags: [String]) {
        guard let gameIndex = data.games.firstIndex(where: { $0.id == gameID }),
              let accountIndex = data.games[gameIndex].accounts.firstIndex(where: { $0.id == accountID }) else { return }
        data.games[gameIndex].accounts[accountIndex].tags = tags
        data.games[gameIndex].accounts[accountIndex].updatedAt = Date()
        save()
    }

    func accountMatches(game: Game, account: GameAccount, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        let loginValues = game.loginFields.map { values[account.id]?[$0.id] ?? "" }
        return ([account.name, account.notes] + account.tags + loginValues)
            .contains { $0.localizedCaseInsensitiveContains(query) }
    }

    func exportURL() throws -> URL {
        let export = ExportData(
            user: data.user,
            games: data.games,
            values: Dictionary(uniqueKeysWithValues: values.map { accountID, fields in
                (accountID.uuidString, Dictionary(uniqueKeysWithValues: fields.map { ($0.key.uuidString, $0.value) }))
            })
        )
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("sivlo-export.json")
        try JSONEncoder.sivlo.encode(export).write(to: url, options: .atomic)
        return url
    }

    func importData(from url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let decoded = try JSONDecoder.sivlo.decode(ExportData.self, from: Data(contentsOf: url))
        data = AppData(user: decoded.user, games: decoded.games)
        values = Dictionary(uniqueKeysWithValues: decoded.values.compactMap { accountID, fields in
            guard let id = UUID(uuidString: accountID) else { return nil }
            return (id, Dictionary(uniqueKeysWithValues: fields.compactMap { fieldID, value in
                UUID(uuidString: fieldID).map { ($0, value) }
            }))
        })
        save()
    }

    func deleteAll() {
        data.games = []
        values = [:]
        save()
    }
}

extension JSONEncoder {
    static var sivlo: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var sivlo: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

enum Keychain {
    private static let service = "com.mokowork.sivlo"
    private static let account = "login-values"

    static func saveValues(_ values: [UUID: [UUID: String]]) {
        let stringValues = Dictionary(uniqueKeysWithValues: values.map { accountID, fields in
            (accountID.uuidString, Dictionary(uniqueKeysWithValues: fields.map { ($0.key.uuidString, $0.value) }))
        })
        guard let data = try? JSONEncoder().encode(stringValues) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(attributes as CFDictionary, nil)
    }

    static func loadValues() -> [UUID: [UUID: String]] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let decoded = try? JSONDecoder().decode([String: [String: String]].self, from: data) else {
            return [:]
        }
        return Dictionary(uniqueKeysWithValues: decoded.compactMap { accountID, fields in
            guard let id = UUID(uuidString: accountID) else { return nil }
            return (id, Dictionary(uniqueKeysWithValues: fields.compactMap { fieldID, value in
                UUID(uuidString: fieldID).map { ($0, value) }
            }))
        })
    }
}
