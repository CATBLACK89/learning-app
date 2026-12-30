import Foundation
import CryptoKit
import Security
import MachO

enum RewardIntegrityError: Error {
    case unreadableKey, invalidSave
    case keychain(OSStatus)
}

// Authenticate the entire local save, including lesson history and unlocks.
// The random signing key is separate from the SwiftData file, in Keychain.
struct GardenSaveSeal: Codable {
    let payload: Data
    let tag: Data

    static func seal(_ game: GardenGame, key: SymmetricKey) throws -> Data {
        let payload = try JSONEncoder().encode(game)
        let tag = Data(HMAC<SHA256>.authenticationCode(for: payload, using: key))
        return try JSONEncoder().encode(GardenSaveSeal(payload: payload, tag: tag))
    }

    static func open(_ data: Data, key: SymmetricKey) throws -> GardenGame {
        guard let sealed = try? JSONDecoder().decode(Self.self, from: data),
              HMAC<SHA256>.isValidAuthenticationCode(sealed.tag, authenticating: sealed.payload, using: key)
        else { throw RewardIntegrityError.invalidSave }
        return try checkedLegacy(sealed.payload)
    }

    static func checkedLegacy(_ data: Data) throws -> GardenGame {
        let game = try JSONDecoder().decode(GardenGame.self, from: data)
        guard game.records.values.allSatisfy({
            $0.completed >= 0 && $0.answers >= $0.completed &&
            $0.answers <= 10_000_000 && $0.withHelp >= 0 && $0.withHelp <= $0.answers
        }), game.records.keys.allSatisfy({ Trail(rawValue: $0) != nil }),
              game.garden.count <= 24 else { throw RewardIntegrityError.invalidSave }
        return GardenGame.restore(data)
    }
}

enum GardenSaveKey {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.lu.bloomgarden.learning",
         kSecAttrAccount as String: "garden-save-integrity-v1"]
    }
    static func load() throws -> SymmetricKey? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw RewardIntegrityError.keychain(status) }
        guard let bytes = result as? Data, bytes.count == 32 else { throw RewardIntegrityError.unreadableKey }
        return SymmetricKey(data: bytes)
    }
    static func create() throws -> SymmetricKey {
        let key = SymmetricKey(size: .bits256)
        var request = query
        request[kSecValueData as String] = key.withUnsafeBytes { Data($0) }
        request[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(request as CFDictionary, nil)
        guard status == errSecSuccess else { throw RewardIntegrityError.keychain(status) }
        return key
    }
    // Used only when the initial database save fails; keep existing signed saves intact.
    static func removeNewKey() { SecItemDelete(query as CFDictionary) }
}


// Best-effort, offline check for recognizable jailbreak artifacts.
// An attacker who controls the device can conceal these indicators.
enum LocalDeviceIntegrity {
    private static let indicators = [
        "/var/jb",
        "/Applications/Cydia.app",
        "/Applications/Sileo.app",
        "/Library/MobileSubstrate/MobileSubstrate.dylib"
    ]

    static func detectsModification(fileExists: (String) -> Bool) -> Bool {
        indicators.contains(where: fileExists)
    }

    // Inspect only libraries loaded into this app, not other installed apps.
    static func detectsInjectedLibrary(_ path: String) -> Bool {
        let lower = path.lowercased()
        let name = (lower as NSString).lastPathComponent
        let known = [
            "fridagadget.dylib", "mobilesubstrate.dylib", "libsubstitute.dylib",
            "libhooker.dylib", "libellekit.dylib", "ellekit.dylib", "tweakinject.dylib"
        ]
        return known.contains(name) || lower.hasPrefix("/var/jb/") ||
            lower.hasPrefix("/private/var/jb/")
    }

    static var isModifiedDevice: Bool {
        #if os(iOS) && !targetEnvironment(simulator) && !targetEnvironment(macCatalyst)
        if detectsModification(fileExists: { FileManager.default.fileExists(atPath: $0) }) {
            return true
        }
        for index in 0..<_dyld_image_count() {
            if let path = _dyld_get_image_name(index),
               detectsInjectedLibrary(String(cString: path)) {
                return true
            }
        }
        return false
        #else
        false
        #endif
    }
}
