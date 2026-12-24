internal import OpenSSL

/// Owns a reference-counted OpenSSL `EVP_PKEY`.
///
/// Both `PrivateKey` and `PublicKey` compose this box instead of inheriting from
/// an encoding type: the shared concern is native resource lifetime, not ASN.1.
internal final class EVPKeyBox: @unchecked Sendable {
    let key: OpaquePointer

    init(owning evpKey: OpaquePointer) {
        key = evpKey
    }

    init(copying evpKey: OpaquePointer) throws {
        guard EVP_PKEY_up_ref(evpKey) == 1 else {
            throw CryptoError.internalError()
        }
        key = evpKey
    }

    deinit {
        EVP_PKEY_free(key)
    }
}


