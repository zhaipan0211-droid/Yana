import Foundation
import CommonCrypto
import CryptoKit
import Security

enum KeyProblem: LocalizedError {
    case invalidKey, password, format, locked, decrypt, encrypt, conflict, storage
    var errorDescription: String? {
        switch self {
        case .invalidKey: return "请检查 DeepSeek API Key，不能包含空格或换行。"
        case .password: return "请使用至少 12 个字符的迁移口令，首尾不留空格。"
        case .format: return "请选择 Yana 导出的 .yanakey 文件。"
        case .locked: return "无法访问本机钥匙串，请解锁并允许 Yana 访问。"
        case .decrypt: return "口令不正确或文件已损坏，原设置未变。"
        case .encrypt: return "加密失败，请重试。"
        case .conflict: return "本机已有密钥，请重新打开 Yana 后重试。"
        case .storage: return "无法读写迁移文件，请检查文件和位置。"
        }
    }
}

struct LocalKey {
    let service: String
    init(service: String = "local.yana.companion.deepseek") { self.service = service }
    // Use the local macOS login keychain. No iCloud entitlement or sync.
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "DeepSeek"]
    }
    func read() throws -> String? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data,
              let value = String(data: data, encoding: .utf8), KeyTransfer.valid(value)
        else { throw KeyProblem.locked }
        return value
    }
    func save(_ key: String, replacing: Bool) throws {
        guard KeyTransfer.valid(key) else { throw KeyProblem.invalidKey }
        let value = [kSecValueData as String: Data(key.utf8)]
        let status: OSStatus
        if replacing {
            status = SecItemUpdate(query as CFDictionary, value as CFDictionary)
        } else {
            var add = query
            add[kSecAttrLabel as String] = "Yana · DeepSeek API Key"
            add[kSecValueData as String] = Data(key.utf8)
            status = SecItemAdd(add as CFDictionary, nil)
        }
        if status == errSecDuplicateItem { throw KeyProblem.conflict }
        guard status == errSecSuccess else { throw KeyProblem.locked }
    }
    func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeyProblem.locked }
    }
}

enum KeyTransfer {
    // V1: authenticated header, 16-byte salt, CryptoKit combined nonce/ciphertext/tag.
    private static let header = Data("YANA-DEEPSEEK-1\n".utf8)
    private static let saltSize = 16
    private static let maxSize = 2048
    static func valid(_ token: String) -> Bool {
        (12...1024).contains(token.utf8.count) && token.utf8.allSatisfy { (33...126).contains($0) }
    }
    static func validPassword(_ password: String) -> Bool {
        password.count >= 12 && password.utf8.count <= 1024 &&
        password == password.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private static func derive(_ password: String, salt: Data) throws -> SymmetricKey {
        guard validPassword(password) else { throw KeyProblem.password }
        let utf8 = Array(password.precomposedStringWithCanonicalMapping.utf8CString)
        var bytes = [UInt8](repeating: 0, count: 32)
        defer { bytes.withUnsafeMutableBytes { _ = memset_s($0.baseAddress!, $0.count, 0, $0.count) } }
        let result = salt.withUnsafeBytes { input in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), utf8, utf8.count-1,
                input.bindMemory(to: UInt8.self).baseAddress, salt.count,
                CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 600_000, &bytes, 32)
        }
        guard result == kCCSuccess else { throw KeyProblem.encrypt }
        return SymmetricKey(data: bytes)
    }
    static func encrypt(_ token: String, password: String) throws -> Data {
        guard valid(token) else { throw KeyProblem.invalidKey }
        guard !password.contains(token) else { throw KeyProblem.password }
        var random = [UInt8](repeating: 0, count: saltSize)
        guard SecRandomCopyBytes(kSecRandomDefault, saltSize, &random) == errSecSuccess else { throw KeyProblem.encrypt }
        let salt = Data(random)
        let key = try derive(password, salt: salt)
        guard let payload = try AES.GCM.seal(Data(token.utf8), using: key, authenticating: header).combined
        else { throw KeyProblem.encrypt }
        return header + salt + payload
    }
    static func decrypt(_ data: Data, password: String) throws -> String {
        let offset = header.count + saltSize
        guard data.count <= maxSize, data.count > offset+28, data.starts(with: header) else { throw KeyProblem.format }
        let salt = data.dropFirst(header.count).prefix(saltSize)
        let key = try derive(password, salt: salt)
        guard let box = try? AES.GCM.SealedBox(combined: data.dropFirst(offset)),
              let plain = try? AES.GCM.open(box, using: key, authenticating: header),
              let token = String(data: plain, encoding: .utf8), valid(token)
        else { throw KeyProblem.decrypt }
        return token
    }
    static func read(_ url: URL) throws -> Data {
        let info = try url.resourceValues(forKeys: [.isRegularFileKey,.fileSizeKey])
        guard info.isRegularFile == true, let count = info.fileSize, count <= maxSize else { throw KeyProblem.format }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        guard let data = try file.read(upToCount: maxSize+1), data.count == count else { throw KeyProblem.format }
        return data
    }
}
