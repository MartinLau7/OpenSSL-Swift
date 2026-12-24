//
//  OpenSSL.swift
//  OpenSSL-Swift
//
//  Created by 𝗠𝗮𝗿𝘁𝗶𝗻 𝗟𝗮𝘂 on 2025-07-09.
//

internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

public actor OpenSSLInitializer {
    public static let shared = OpenSSLInitializer()

    private var initialized = false
    private var defaultProvider: OpaquePointer?
    private var legacyProvider: OpaquePointer?

    private init() {}

    /// Loads OpenSSL providers once for the lifetime of the process.
    ///
    /// This call is idempotent. Providers intentionally remain loaded until process exit;
    /// OpenSSL releases them automatically via its `atexit` handler (`OPENSSL_cleanup()`).
    /// Explicitly unloading the `default` provider is unsafe because OpenSSL never
    /// auto-loads it again after an explicit unload.
    ///
    /// - Parameter includeLegacyProvider: When `true`, also loads the `legacy` provider,
    ///   enabling weak algorithms such as MD4, RC4 and DES (needed by some legacy PKCS#12 files).
    ///   Disabled by default.
    public func loadAllProvider(includeLegacyProvider: Bool = false) throws {
        guard !initialized else {
            return
        }
        guard defaultProvider == nil, legacyProvider == nil else {
            return
        }

        // load default provider
        guard let defaultProv = OSSL_PROVIDER_load(nil, "default") else {
            throw CryptoError.internalError()
        }

        var legacyProv: OpaquePointer?
        if includeLegacyProvider {
            guard let loaded = OSSL_PROVIDER_load(nil, "legacy") else {
                OSSL_PROVIDER_unload(defaultProv)
                throw CryptoError.internalError()
            }
            legacyProv = loaded
        }

        defaultProvider = defaultProv
        legacyProvider = legacyProv
        initialized = true
    }
}
