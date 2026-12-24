import Logging

internal import OpenSSL
internal import COpenSSL

#if canImport(FoundationNetworking)
    import FoundationNetworking
#else
    import Foundation
#endif

public struct OCSPClient: Sendable {
    private let logger: Logger
    private let trustStore: CertificateTrustStore?

    /// - Parameter trustStore: Trust anchors used to verify the OCSP responder's signature.
    ///   When `nil`, the response signature is not verified.
    public init(logger: Logger = Logger(label: "OpenSSLSwift.OCSPClient"), trustStore: CertificateTrustStore? = nil) {
        self.logger = logger
        self.trustStore = trustStore
    }

    /// Checks whether the certificate advertises an OCSP responder in its Authority Information Access extension.
    public static func supportsOCSP(certificate: Certificate) -> Bool {
        let ocspURLs = X509_get1_ocsp(certificate.x509)
        defer { X509_email_free(ocspURLs) }

        return cc_sk_OPENSSL_STRING_num(ocspURLs) > 0
    }

    /// Request Certificate Status
    /// - Parameters:
    ///   - certificate: the leaf certificate to check
    ///   - issuer: the certificate issuer
    /// - Returns: OCSP Status
    @available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
    public func requestCertificateStatus(_ certificate: Certificate, issuer: Certificate) async throws -> OCSPStatus {
        guard Self.supportsOCSP(certificate: certificate) else {
            throw OCSPError.unSupportsOCSP
        }

        let ocspRequest = try OCSPRequest(certificate: certificate, issuer: issuer)
        var request = URLRequest(url: ocspRequest.endpoint, timeoutInterval: 30)
        request.addValue("application/ocsp-request", forHTTPHeaderField: "Content-Type")
        request.httpBody = ocspRequest.requestDER
        request.httpMethod = "POST"

        let (responseBody, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OCSPError.badResponse
        }
        guard httpResponse.statusCode == 200 else {
            logger.error("OCSP BadResponse: \(httpResponse.statusCode)")
            throw OCSPError.requestError(statusCode: httpResponse.statusCode)
        }
        guard let contentType = response.mimeType, contentType == "application/ocsp-response" else {
            throw OCSPError.badResponse
        }
        guard !responseBody.isEmpty else {
            throw OCSPError.emptyResponseBody
        }

        let resp = try OCSPResponse(der: responseBody, cert: certificate, issuer: issuer, trustStore: trustStore)
        guard resp.responseStatus == .successful else {
            throw OCSPError.responseError(statusCode: resp.responseStatus.rawValue)
        }
        return resp.ocspStatus
    }
}
