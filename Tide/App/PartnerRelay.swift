import Foundation
import Security

/// Talks to web/functions/partner.mjs. Ids and tokens go in the body, never in
/// the address, and nothing is cached.
struct PartnerRelay: PartnerTransport {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        config.httpShouldSetCookies = false
        return URLSession(configuration: config)
    }()

    func put(id: String, token: String, blob: String) async throws {
        try await send(["op": "put", "id": id, "token": token, "blob": blob])
    }

    func delete(id: String, token: String) async throws {
        try await send(["op": "delete", "id": id, "token": token])
    }

    private func send(_ body: [String: String]) async throws {
        var request = URLRequest(url: PartnerShare.site.appendingPathComponent("api/partner"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        let (_, response) = try await Self.session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode {
        case 204: return
        case 403: throw PartnerTransportError.refused
        default: throw PartnerTransportError.unavailable
        }
    }
}

/// The invite's secrets, in this phone's keychain. They stay on this phone and
/// aren't in backups.
struct PartnerKeychain: PartnerSecretStore {
    struct Failure: Error { let status: OSStatus }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "tidaily.partner",
         kSecAttrAccount as String: "secrets"]
    }

    func load() -> PartnerSecrets {
        var ask = query
        ask[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(ask as CFDictionary, &found) == errSecSuccess, let data = found as? Data,
              let secrets = try? JSONDecoder().decode(PartnerSecrets.self, from: data) else { return PartnerSecrets() }
        return secrets
    }

    func save(_ secrets: PartnerSecrets) throws {
        let data = try JSONEncoder().encode(secrets)
        var status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw Failure(status: status) }
    }
}
