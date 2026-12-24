#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

public struct OCSPStatus: Codable {
    public enum CertState: Int32, Codable {
        case good = 0
        case revoked = 1
        case unknown = 2
        //        case requestedCertificateNotInResponse = 99
    }

    public var certStatus: CertState
    public var reason: Int32
    public var serialNumber: String

    public var isExpired = false
    public var thisUpdateDate: Date?
    public var nextUpdateDate: Date?
    public var revocationDate: Date?

    public init(certStatus: CertState, reason: Int32, serialNumber: String = "", isExpired: Bool = false, thisUpdate: Date? = nil, nextUpdate: Date? = nil, revocationAt: Date? = nil) {
        self.certStatus = certStatus
        self.serialNumber = serialNumber
        self.reason = reason

        self.isExpired = isExpired
        thisUpdateDate = thisUpdate
        nextUpdateDate = nextUpdate
        revocationDate = revocationAt
    }
}
