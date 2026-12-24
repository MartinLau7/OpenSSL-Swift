internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

/// A store of trusted CA certificates used for X.509 chain verification,
/// for example when verifying CMS signatures or OCSP responses.
///
/// Instances are marked `@unchecked Sendable` because the underlying `X509_STORE`
/// is not thread-safe for concurrent mutation. Do not call `addCertificate(_:)`
/// while another thread is using the store for verification.
public final class CertificateTrustStore: @unchecked Sendable {
    let store: OpaquePointer

    /// Creates an empty trust store.
    public init() throws {
        guard let store = X509_STORE_new() else {
            throw CryptoError.internalError()
        }
        self.store = store
    }

    /// Creates a trust store populated with the given trust anchors.
    public convenience init(certificates: [Certificate]) throws {
        try self.init()
        for certificate in certificates {
            try addCertificate(certificate)
        }
    }

    /// Loads the default CA certificates configured on the system.
    public static func system() throws -> Self {
        let trustStore = try Self()
        guard X509_STORE_set_default_paths(trustStore.store) == 1 else {
            throw CryptoError.internalError()
        }
        return trustStore
    }

    /// Adds a certificate as a trust anchor. Adding the same certificate twice is ignored.
    public func addCertificate(_ certificate: Certificate) throws {
        if X509_STORE_add_cert(store, certificate.x509) == 1 {
            return
        }
        let code = ERR_peek_last_error()
        if ERR_GET_REASON(code) == X509_R_CERT_ALREADY_IN_HASH_TABLE {
            ERR_clear_error()
            return
        }
        throw CryptoError.internalError()
    }

    deinit {
        X509_STORE_free(store)
    }
}
