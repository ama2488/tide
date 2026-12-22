import Foundation
import CryptoKit

/// One invite. The link carries the id and the key; the token stays on this
/// phone and is what lets it change or delete the record.
struct PartnerShare: Codable, Equatable {
    let id: String
    let key: String
    let token: String

    static let site = URL(string: "https://tidaily.netlify.app")!

    static func make() -> PartnerShare {
        func random(_ count: Int) -> String {
            // a symmetric key is random bytes from the system
            SymmetricKey(size: .init(bitCount: count * 8)).withUnsafeBytes { Data($0) }.base64URL
        }
        return PartnerShare(id: random(16), key: random(32), token: random(32))
    }

    /// Browsers never send the part after "#", so the server can't see the key.
    var link: URL { URL(string: "\(Self.site.absoluteString)/partner/#\(id).\(key)")! }
}

enum PartnerCipher {
    enum Failure: Error { case tooLong, badKey, unreadable }

    /// Every record is padded to this, so its size says nothing about it.
    static let recordBytes = 1024

    static func seal(_ record: PartnerRecord, with share: PartnerShare, nonce: AES.GCM.Nonce = .init()) throws -> String {
        guard let key = Data(base64URL: share.key), key.count == 32 else { throw Failure.badKey }
        var plain = try JSONEncoder().encode(record)
        guard plain.count <= recordBytes else { throw Failure.tooLong }
        plain.append(Data(repeating: 0x20, count: recordBytes - plain.count))   // spaces, which JSON ignores
        let box = try AES.GCM.seal(plain, using: SymmetricKey(data: key), nonce: nonce,
                                   authenticating: Data(share.id.utf8))
        guard let sealed = box.combined else { throw Failure.unreadable }
        return sealed.base64URL
    }

    /// What the partner's page does. The app only needs it for its tests.
    static func open(_ blob: String, with share: PartnerShare) throws -> PartnerRecord {
        guard let key = Data(base64URL: share.key), let sealed = Data(base64URL: blob) else { throw Failure.unreadable }
        let plain = try AES.GCM.open(try AES.GCM.SealedBox(combined: sealed), using: SymmetricKey(data: key),
                                     authenticating: Data(share.id.utf8))
        return try JSONDecoder().decode(PartnerRecord.self, from: plain)
    }
}

extension Data {
    var base64URL: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(base64URL text: String) {
        var s = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        s += String(repeating: "=", count: (4 - s.count % 4) % 4)
        self.init(base64Encoded: s)
    }
}
