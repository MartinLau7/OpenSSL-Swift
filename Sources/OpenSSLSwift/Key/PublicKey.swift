//
//  PublicKey.swift
//  OpenSSL-Swift
//

internal import COpenSSL
internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

/// An OpenSSL `EVP_PKEY` holding only the public half of a key pair.
///
/// `EVP_PKEY` uses atomic reference counting in OpenSSL 3 and instances are never
/// mutated after construction, so a `PublicKey` may be shared across concurrency domains.
public final class PublicKey: @unchecked Sendable, Equatable, Hashable {
    let box: EVPKeyBox

    init(owning evpKey: OpaquePointer) {
        box = EVPKeyBox(owning: evpKey)
    }

    init(copying evpKey: OpaquePointer) throws {
        box = try EVPKeyBox(copying: evpKey)
    }

    // MARK: - Decoding

    public static func decode(fromDER data: Data) throws -> Self {
        guard !data.isEmpty else {
            throw KeyError.invalidDERData
        }
        return try data.withReadOnlyMemoryBIO { bio in
            guard let key = d2i_PUBKEY_bio(bio, nil) else {
                throw CryptoError.internalError()
            }
            return Self(owning: key)
        }
    }

    public static func decode(fromPEM data: Data) throws -> Self {
        guard !data.isEmpty else {
            throw KeyError.invalidPEMDocument
        }
        return try data.withReadOnlyMemoryBIO { bio in
            guard let key = PEM_read_bio_PUBKEY(bio, nil, nil, nil) else {
                throw CryptoError.internalError()
            }
            return Self(owning: key)
        }
    }

    // MARK: - Properties

    public var keyType: KeyType {
        KeyType(evpKey: box.key)
    }

    public var bitLength: Int {
        Int(EVP_PKEY_get_bits(box.key))
    }

    // MARK: - Export

    /// Exports the key in PEM format (SubjectPublicKeyInfo).
    public func pemString() throws -> String {
        let data = try KeyIO.export { PEM_write_bio_PUBKEY($0, box.key) }
        return String(decoding: data, as: UTF8.self)
    }

    /// Exports the key in DER format (SubjectPublicKeyInfo).
    public func derBytes() throws -> Data {
        try KeyIO.export { i2d_PUBKEY_bio($0, box.key) }
    }

    // MARK: - Verification

    /// Verifies a signature over `data`.
    ///
    /// - Parameters:
    ///   - signature: The signature bytes to verify.
    ///   - data: The original message.
    ///   - digest: Digest used when signing; ignored for pure EdDSA keys (`Ed25519` / `Ed448`).
    /// - Returns: `true` when the signature is valid; `false` when it does not match.
    public func verify(
        signature: Data,
        for data: Data,
        digest: DigestAlgorithm? = .sha256
    ) throws -> Bool {
        guard keyType.supportsSigning else {
            throw KeyError.unsupportedOperation
        }
        guard keyType.isPureEdDSA || digest != nil else {
            throw KeyError.unsupportedOperation
        }
        let mdName: String? = keyType.isPureEdDSA ? nil : digest?.rawValue

        guard let ctx = EVP_MD_CTX_new() else {
            throw CryptoError.internalError()
        }
        defer { EVP_MD_CTX_free(ctx) }

        let initialized = KeyIO.withOptionalCString(mdName) { mdPtr in
            EVP_DigestVerifyInit_ex(ctx, nil, mdPtr, nil, nil, box.key, nil) == 1
        }
        guard initialized else {
            throw CryptoError.internalError()
        }

        return signature.withUnsafeBytes { sigRaw in
            data.withUnsafeBytes { dataRaw in
                EVP_DigestVerify(ctx, sigRaw.baseAddress, sigRaw.count, dataRaw.baseAddress, dataRaw.count)
            }
        } == 1
    }
}

// MARK: - Equatable & Hashable

extension PublicKey {
    public static func == (lhs: PublicKey, rhs: PublicKey) -> Bool {
        EVP_PKEY_eq(lhs.box.key, rhs.box.key) == 1
    }

    public func hash(into hasher: inout Hasher) {
        KeyIO.hash(into: &hasher, of: box.key)
    }
}
