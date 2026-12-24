import Testing

@testable import OpenSSLSwift

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

@Suite("Key Tests")
struct KeyTests {
    @Test("Generate all supported key types")
    func generateAllTypes() throws {
        let cases: [(KeyType, Int)] = [
            (.rsa, 2048),
            (.rsaPSS, 2048),
            (.ec(curve: "prime256v1"), 256),
            (.ed25519, 256),
            (.ed448, 456),
            (.x25519, 253),
            (.x448, 448),
        ]

        for (type, expectedBits) in cases {
            let privateKey = try PrivateKey.generate(type: type, bits: 2048)
            #expect(privateKey.keyType == type)
            #expect(privateKey.bitLength == expectedBits)
            #expect(privateKey.publicKey.keyType == type)
            #expect(privateKey.publicKey.bitLength == expectedBits)
        }
    }

    @Test("Private key PEM and DER round-trip for RSA, EC and Ed25519")
    func privateKeyRoundTrip() throws {
        for type in [KeyType.rsa, .ec(curve: "prime256v1"), .ed25519] {
            let key = try PrivateKey.generate(type: type, bits: 2048)

            let pem = try key.pemString()
            let fromPEM = try PrivateKey.decode(fromPEM: Data(pem.utf8))
            #expect(fromPEM == key)
            #expect(fromPEM.keyType == type)

            let der = try key.derBytes()
            let fromDER = try PrivateKey.decode(fromDER: der)
            #expect(fromDER == key)
            #expect(fromDER.keyType == type)

            #expect(try fromPEM.pemString() == pem)
            #expect(try fromDER.derBytes() == der)
        }
    }

    @Test("Public key PEM and DER round-trip and equality")
    func publicKeyRoundTrip() throws {
        for type in [KeyType.rsa, .ec(curve: "prime256v1"), .ed25519] {
            let privateKey = try PrivateKey.generate(type: type, bits: 2048)
            let publicKey = privateKey.publicKey

            let fromDER = try PublicKey.decode(fromDER: publicKey.derBytes())
            #expect(fromDER == publicKey)
            #expect(fromDER.keyType == type)

            let fromPEM = try PublicKey.decode(fromPEM: Data(try publicKey.pemString().utf8))
            #expect(fromPEM == publicKey)
            #expect(try fromPEM.derBytes() == publicKey.derBytes())

            let other = try PrivateKey.generate(type: type, bits: 2048).publicKey
            #expect(other != publicKey)
        }
    }

    @Test("Sign and verify with RSA, ECDSA and Ed25519")
    func signAndVerify() throws {
        let message = Data("OpenSSL-Swift key test".utf8)
        let tampered = Data("OpenSSL-Swift key TEST".utf8)

        let rsa = try PrivateKey.generate(type: .rsa, bits: 2048)
        let rsaSig = try rsa.sign(message)
        #expect(try rsa.publicKey.verify(signature: rsaSig, for: message))
        #expect(try !rsa.publicKey.verify(signature: rsaSig, for: tampered))
        #expect(try !rsa.publicKey.verify(signature: rsaSig, for: message, digest: .sha512))

        let ec = try PrivateKey.generate(type: .ec(curve: "prime256v1"))
        let ecSig = try ec.sign(message, digest: .sha384)
        #expect(try ec.publicKey.verify(signature: ecSig, for: message, digest: .sha384))
        #expect(try !ec.publicKey.verify(signature: ecSig, for: message, digest: .sha256))

        let ed = try PrivateKey.generate(type: .ed25519)
        let edSig = try ed.sign(message, digest: nil)
        #expect(try ed.publicKey.verify(signature: edSig, for: message, digest: nil))
        #expect(try !ed.publicKey.verify(signature: edSig, for: tampered, digest: nil))
    }

    @Test("Unsupported operations and invalid input throw")
    func errorCases() throws {
        #expect(throws: KeyError.invalidDERData) {
            try PrivateKey.decode(fromDER: Data())
        }
        #expect(throws: KeyError.invalidPEMDocument) {
            try PrivateKey.decode(fromPEM: Data())
        }
        #expect(throws: KeyError.invalidDERData) {
            try PublicKey.decode(fromDER: Data())
        }
        #expect(throws: KeyError.invalidPEMDocument) {
            try PublicKey.decode(fromPEM: Data())
        }
        #expect(throws: KeyError.invalidKeySize) {
            try PrivateKey.generate(type: .rsa, bits: 512)
        }
        #expect(throws: KeyError.unsupportedKeyType) {
            try PrivateKey.generate(type: .ec(curve: nil))
        }
        #expect(throws: KeyError.unsupportedKeyType) {
            try PrivateKey.generate(type: .dsa)
        }

        let x25519 = try PrivateKey.generate(type: .x25519)
        #expect(throws: KeyError.unsupportedOperation) {
            try x25519.sign(Data("test".utf8))
        }
        #expect(throws: KeyError.unsupportedOperation) {
            try x25519.publicKey.verify(signature: Data(), for: Data("test".utf8))
        }
    }

    @Test("Hashable keys work in sets")
    func hashableKeys() throws {
        let key = try PrivateKey.generate(type: .ec(curve: "prime256v1"))
        let same = try PrivateKey.decode(fromDER: key.derBytes())
        let other = try PrivateKey.generate(type: .ec(curve: "prime256v1"))

        #expect(Set([key, same, other]).count == 2)
        #expect(Set([key.publicKey, same.publicKey, other.publicKey]).count == 2)
    }
}
