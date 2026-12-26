import Foundation

@main struct KeyChecks {
    static func rejects<T>(_ action: () throws -> T) {
        do { _ = try action(); fatalError("Expected failure") } catch {}
    }
    static func main() throws {
        let id = UUID().uuidString
        let secret = "test-only-" + UUID().uuidString
        let password = "口令-" + UUID().uuidString
        let sealed = try KeyTransfer.encrypt(secret, password: password)
        let other = try KeyTransfer.encrypt(secret, password: password)
        precondition(sealed != other && sealed.range(of: Data(secret.utf8)) == nil && sealed.range(of: Data(password.utf8)) == nil)
        let path = FileManager.default.temporaryDirectory.appendingPathComponent(id+".yanakey")
        try sealed.write(to: path, options: .atomic)
        defer { try? FileManager.default.removeItem(at: path) }
        let token = try KeyTransfer.decrypt(KeyTransfer.read(path), password: password)
        precondition(token == secret)
        rejects { try KeyTransfer.decrypt(sealed, password: password+"!") }
        rejects { try KeyTransfer.decrypt(sealed.prefix(9), password: password) }
        rejects { try KeyTransfer.encrypt(secret, password: "short") }
        rejects { try KeyTransfer.encrypt(secret, password: secret) }
        rejects { try KeyTransfer.encrypt("bad\nkey", password: password) }
        var broken = sealed
        broken[broken.count-1] ^= 1
        rejects { try KeyTransfer.decrypt(broken, password: password) }
        try Data(repeating: 0, count: 2049).write(to: path)
        rejects { try KeyTransfer.read(path) }
        print("Encrypted transfer and rejection checks passed.")
        let vault = LocalKey(service: "local.yana.test."+id)
        let initial = try vault.read()
        precondition(initial == nil)
        try vault.save(token, replacing: false)
        defer { try? vault.remove() }
        let reopened = LocalKey(service: "local.yana.test."+id)
        rejects { try reopened.save("test-only-"+id, replacing: false) }
        rejects { try reopened.save(KeyTransfer.decrypt(broken, password: password), replacing: true) }
        let saved = try reopened.read()
        precondition(saved == secret)
        try reopened.save("test-only-"+id, replacing: true)
        let replaced = try vault.read()
        precondition(replaced == "test-only-"+id)
        try vault.remove()
        let empty = try reopened.read()
        precondition(empty == nil)
        print("Temporary keychain save, read, replace, remove passed.")
    }
}
