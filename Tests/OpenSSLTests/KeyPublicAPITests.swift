import Testing

import OpenSSLSwift

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

/// Uses a plain `import OpenSSLSwift` (no `@testable`) so any accidental
/// access-level regression on the public key API fails the build.
@Suite("Key Public API Surface")
struct KeyPublicAPITests {
    @Test("PrivateKey and PublicKey properties are publicly readable")
    func keyPropertiesArePublic() throws {
        let key = try PrivateKey.generate(type: .ec(curve: "prime256v1"))
        let keyType: PrivateKey.PrivateKeyType = key.keyType
        #expect(keyType == .ec(curve: "prime256v1"))
        #expect(key.bitLength == 256)

        let publicKey: PublicKey = key.publicKey
        #expect(publicKey.keyType == keyType)
        #expect(publicKey.bitLength == key.bitLength)

        let message = Data("public API".utf8)
        let signature = try key.sign(message)
        #expect(try publicKey.verify(signature: signature, for: message))
        let decoded = try PrivateKey.decode(fromDER: key.derBytes())
        #expect(key == decoded)
    }
}
