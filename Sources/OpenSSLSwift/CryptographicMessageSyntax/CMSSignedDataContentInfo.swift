//
//  CMSSignedDataContentInfo.swift
//  OpenSSL-Swift
//
//  Created by 𝗠𝗮𝗿𝘁𝗶𝗻 𝗟𝗮𝘂 on 2025-06-24.
//

internal import COpenSSL
internal import OpenSSL

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

public class CMSSignedDataContentInfo: CMSPayload {
    let cms: OpaquePointer

    public var type: ObjectIdentifier {
        .pkcs7_signedData
    }

    init(owning cms: OpaquePointer) {
        self.cms = cms
    }

    deinit {
        CMS_ContentInfo_free(cms)
    }

    /// Verifies the CMS signature and validates the signer certificate chain against `trustStore`,
    /// then returns the signed payload.
    public func readPayload(trustStore: CertificateTrustStore) throws -> Data {
        try verifyAndReadPayload(store: trustStore.store, verifySignerCertificate: true)
    }

    /// Verifies only the CMS signature integrity, without validating the signer certificate chain.
    ///
    /// This does not establish signer authenticity: a self-signed signer can pass this check.
    /// Use `readPayload(trustStore:)` whenever signer identity or trust chaining matters.
    public func readPayload() throws -> Data {
        try verifyAndReadPayload(store: nil, verifySignerCertificate: false)
    }

    private func verifyAndReadPayload(store: OpaquePointer?, verifySignerCertificate: Bool) throws -> Data {
        guard let out = BIO_new(BIO_s_mem()) else {
            throw CryptoError.internalError()
        }
        defer {
            BIO_free(out)
        }
        var flags: UInt32 = numericCast(CMS_BINARY)
        if !verifySignerCertificate {
            flags |= numericCast(CMS_NO_SIGNER_CERT_VERIFY)
        }
        guard CMS_verify(cms, nil, store, nil, out, flags) == 1 else {
            throw CMSError.verificationFailed
        }
        var dataPtr: UnsafeMutablePointer<CChar>?
        let length = cc_BIO_get_mem_data(out, &dataPtr)
        guard let ptr = dataPtr, length > 0 else {
            throw CMSError.payloadIsEmpty
        }
        return Data(bytes: ptr, count: Int(length))
    }
}
