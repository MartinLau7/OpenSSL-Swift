//
//  PrivateKey.swift
//  OpenSSL-Swift
//
//  Created by 𝗠𝗮𝗿𝘁𝗶𝗻 𝗟𝗮𝘂 on 2025-07-02.
//

internal import COpenSSL
internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

/// An OpenSSL `EVP_PKEY` holding a private key.
///
/// `EVP_PKEY` uses atomic reference counting in OpenSSL 3 and instances are never
/// mutated after construction, so a `PrivateKey` may be shared across concurrency domains.
public final class PrivateKey: @unchecked Sendable, Equatable, Hashable {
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
            guard let key = d2i_PrivateKey_bio(bio, nil) else {
                throw CryptoError.internalError()
            }
            return Self(owning: key)
        }
    }

    public static func decode(fromPEM data: Data, passphrase: String? = nil) throws -> Self {
        guard !data.isEmpty else {
            throw KeyError.invalidPEMDocument
        }

        return try data.withReadOnlyMemoryBIO { bio in
            // PEM_def_callback() calls strlen(userdata), so the passphrase must be NUL-terminated.
            guard let key = passphrase?.withCString({ cString in
                PEM_read_bio_PrivateKey(bio, nil, nil, UnsafeMutableRawPointer(mutating: cString))
            }) ?? PEM_read_bio_PrivateKey(bio, nil, nil, nil) else {
                throw CryptoError.internalError()
            }
            return Self(owning: key)
        }
    }

    // MARK: - Generation

    /// Generates a new private key.
    ///
    /// - Parameters:
    ///   - type: Algorithm to generate. `.rsa` and `.rsaPSS` use `bits`;
    ///     `.ec(curve:)` uses the OpenSSL curve name (e.g. `"prime256v1"`, `"secp384r1"`).
    ///   - bits: RSA modulus size in bits (1024...16384); ignored for other algorithms.
    public static func generate(type: KeyType, bits: Int = 2048) throws -> Self {
        guard let name = type.keygenName else {
            throw KeyError.unsupportedKeyType
        }

        var curveNID: Int32 = 0
        switch type {
        case .rsa, .rsaPSS:
            guard (1024...16384).contains(bits) else {
                throw KeyError.invalidKeySize
            }
        case .ec(let curve):
            guard let curve else {
                throw KeyError.unsupportedKeyType
            }
            curveNID = curve.withCString { OBJ_txt2nid($0) }
            guard curveNID != 0 else {
                throw KeyError.unsupportedKeyType
            }
        default:
            break
        }

        guard let ctx = EVP_PKEY_CTX_new_from_name(nil, name, nil) else {
            throw CryptoError.internalError()
        }
        defer { EVP_PKEY_CTX_free(ctx) }

        guard EVP_PKEY_keygen_init(ctx) == 1 else {
            throw CryptoError.internalError()
        }

        switch type {
        case .rsa, .rsaPSS:
            guard EVP_PKEY_CTX_set_rsa_keygen_bits(ctx, Int32(bits)) == 1 else {
                throw KeyError.keyGenerationFailed
            }
        case .ec:
            guard EVP_PKEY_CTX_set_ec_paramgen_curve_nid(ctx, curveNID) == 1 else {
                throw KeyError.keyGenerationFailed
            }
        default:
            break
        }

        var evpKey: OpaquePointer?
        guard EVP_PKEY_keygen(ctx, &evpKey) == 1, let evpKey else {
            throw KeyError.keyGenerationFailed
        }
        return Self(owning: evpKey)
    }

    // MARK: - Properties

    public var keyType: PrivateKeyType {
        KeyType(evpKey: box.key)
    }

    public var bitLength: Int {
        Int(EVP_PKEY_get_bits(box.key))
    }

    public var publicKey: PublicKey {
        guard let evpKey = KeyIO.publicKeyCopy(of: box.key) else {
            preconditionFailure("Failed to extract public key from an existing private key")
        }
        return PublicKey(owning: evpKey)
    }

    // MARK: - Export

    /// Exports the key as an unencrypted PKCS#8 PEM document.
    public func pemString() throws -> String {
        let data = try KeyIO.export { PEM_write_bio_PKCS8PrivateKey($0, box.key, nil, nil, 0, nil, nil) }
        return String(decoding: data, as: UTF8.self)
    }

    /// Exports the key as an unencrypted PKCS#8 DER document.
    public func derBytes() throws -> Data {
        try KeyIO.export { i2d_PKCS8PrivateKey_bio($0, box.key, nil, nil, 0, nil, nil) }
    }

    // MARK: - Signing

    /// Signs `data` with this private key.
    ///
    /// - Parameters:
    ///   - data: The message to sign.
    ///   - digest: Digest to use for RSA / ECDSA / DSA; ignored for pure EdDSA keys.
    /// - Returns: The signature bytes.
    public func sign(_ data: Data, digest: DigestAlgorithm? = .sha256) throws -> Data {
        let type = keyType
        guard type.supportsSigning, type.isPureEdDSA || digest != nil else {
            throw KeyError.unsupportedOperation
        }
        let mdName: String? = type.isPureEdDSA ? nil : digest?.rawValue

        guard let ctx = EVP_MD_CTX_new() else {
            throw CryptoError.internalError()
        }
        defer { EVP_MD_CTX_free(ctx) }

        let initialized = KeyIO.withOptionalCString(mdName) { mdPtr in
            EVP_DigestSignInit_ex(ctx, nil, mdPtr, nil, nil, box.key, nil) == 1
        }
        guard initialized else {
            throw CryptoError.internalError()
        }

        var signatureLength = 0
        let lengthOK = data.withUnsafeBytes { raw in
            EVP_DigestSign(ctx, nil, &signatureLength, raw.baseAddress, raw.count) == 1
        }
        guard lengthOK, signatureLength > 0 else {
            throw KeyError.signingFailed
        }

        var signature = [UInt8](repeating: 0, count: signatureLength)
        let signed = signature.withUnsafeMutableBytes { sigRaw in
            data.withUnsafeBytes { dataRaw in
                EVP_DigestSign(ctx, sigRaw.baseAddress, &signatureLength, dataRaw.baseAddress, dataRaw.count) == 1
            }
        }
        guard signed else {
            throw KeyError.signingFailed
        }
        return Data(signature.prefix(signatureLength))
    }
}

// MARK: - Backwards-compatible type name

extension PrivateKey {
    public typealias PrivateKeyType = KeyType
}
// MARK: - Equatable & Hashable

extension PrivateKey {
    public static func == (lhs: PrivateKey, rhs: PrivateKey) -> Bool {
        EVP_PKEY_eq(lhs.box.key, rhs.box.key) == 1
    }

    public func hash(into hasher: inout Hasher) {
        KeyIO.hash(into: &hasher, of: box.key)
    }
}
