internal import COpenSSL
internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

/// Internal helpers shared by `PrivateKey` and `PublicKey`.
enum KeyIO {
    static func withOptionalCString<T>(
        _ value: String?,
        _ body: (UnsafePointer<CChar>?) throws -> T
    ) rethrows -> T {
        guard let value else { return try body(nil) }
        return try value.withCString { try body($0) }
    }

    static func curveName(of evpKey: OpaquePointer) -> String? {
        var buffer = [CChar](repeating: 0, count: 128)
        var length = 0
        let ok = "group".withCString { name in
            EVP_PKEY_get_utf8_string_param(evpKey, name, &buffer, buffer.count, &length)
        }
        guard ok == 1, length > 0, length <= buffer.count else { return nil }
        return String(decoding: buffer.prefix(length).map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }

    /// Extracts a public-only `EVP_PKEY` via a SubjectPublicKeyInfo round-trip.
    static func publicKeyCopy(of evpKey: OpaquePointer) -> OpaquePointer? {
        guard let bio = BIO_new(BIO_s_mem()) else { return nil }
        defer { BIO_free(bio) }
        guard i2d_PUBKEY_bio(bio, evpKey) == 1 else { return nil }

        var pointer: UnsafeMutablePointer<CChar>?
        let length = cc_BIO_get_mem_data(bio, &pointer)
        guard let pointer, length > 0 else { return nil }
        let der = Data(bytes: pointer, count: Int(length))

        return der.withReadOnlyMemoryBIO { readBio in
            d2i_PUBKEY_bio(readBio, nil)
        }
    }

    static func export(_ write: (OpaquePointer) -> Int32) throws -> Data {
        guard let bio = BIO_new(BIO_s_mem()) else {
            throw CryptoError.internalError()
        }
        defer { BIO_free(bio) }

        guard write(bio) == 1 else {
            throw CryptoError.internalError()
        }

        var pointer: UnsafeMutablePointer<CChar>?
        let length = cc_BIO_get_mem_data(bio, &pointer)
        guard let pointer, length > 0 else {
            throw KeyError.keyExportFailed
        }
        return Data(bytes: pointer, count: Int(length))
    }

    static func hash(into hasher: inout Hasher, of evpKey: OpaquePointer) {
        hasher.combine(EVP_PKEY_get_base_id(evpKey))
        hasher.combine(EVP_PKEY_get_bits(evpKey))
        if case .ec(let curve) = KeyType(evpKey: evpKey) {
            hasher.combine(curve)
        }
    }
}
