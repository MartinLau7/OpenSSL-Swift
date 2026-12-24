import Testing

import OpenSSLSwift

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

@Suite("P1 Public API Surface")
struct P1PublicAPITests {
    @Test("OCSPStatus properties are publicly readable")
    func ocspStatusPublicProperties() {
        let status = OCSPStatus(certStatus: .good, reason: 0, serialNumber: "1001")
        #expect(status.certStatus == .good)
        #expect(status.reason == 0)
        #expect(status.serialNumber == "1001")
        #expect(status.isExpired == false)
        #expect(status.thisUpdateDate == nil)
        #expect(status.nextUpdateDate == nil)
        #expect(status.revocationDate == nil)
    }
}
