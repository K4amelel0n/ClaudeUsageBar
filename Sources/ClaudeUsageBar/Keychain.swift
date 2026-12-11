import Foundation
import Security

enum KeychainError: LocalizedError {
    case notFound
    case denied
    case malformed

    var errorDescription: String? {
        switch self {
        case .notFound: return "No Claude Code credentials found in Keychain. Log in to Claude Code first."
        case .denied: return "Keychain access denied. Allow the app to read the item."
        case .malformed: return "Unexpected credentials format."
        }
    }
}

/// Reads the OAuth token stored by Claude Code in the macOS Keychain.
enum Keychain {
    private static let service = "Claude Code-credentials"

    static func readAccessToken() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess: break
        case errSecItemNotFound: throw KeychainError.notFound
        default: throw KeychainError.denied
        }
        guard let data = result as? Data,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String
        else { throw KeychainError.malformed }
        return token
    }
}
