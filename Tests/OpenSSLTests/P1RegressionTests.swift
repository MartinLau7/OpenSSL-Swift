import Testing

@testable import OpenSSLSwift

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

@Suite("P1 Regression Tests")
struct P1RegressionTests {
    // Self-signed trusted/untrusted root CAs, leaf certificates, CMS SignedData,
    // and an OCSP basic response generated offline with OpenSSL 3.5 (passphrase-free, 100-year validity).
    private static let trustedCABase64 = #"""
    MIIDJzCCAg+gAwIBAgIUetznu64dJNFErFeIAva8TzUxD3gwDQYJKoZIhvcNAQELBQAwGjEYMBYGA1UEAwwPUDEgVGVzdCBSb290IENBMCAXDTI2MTIyNDE3
    MDEzM1oYDzIxMjYxMTMwMTcwMTMzWjAaMRgwFgYDVQQDDA9QMSBUZXN0IFJvb3QgQ0EwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCnV+xKRXPy
    rYH+TGz53muvv/JmThbC4xVR8gPwg5P3WHD/Z0a4QE2UhLXTX7p7h6w11c7d/AIvoxtnj0sHPEi58EFhQrDDFdKzoz2Gt1UrilHbfYzv7dhoJFk8ETAexJ4+
    whd8QFaAhrn2q+aytxeJ0tOP6frnl0uckv4Vx+1whf4NylAr814lqVuey+Ytr5YKUjILUbDrC96CCAWU1xwO4WksWMCal/XidXpEwqF7MlDYTPGn6ccnUpXt
    PCpE0VEgQQl3unqB1qfZjauEehFjE8ZA2HLEpn4nEq7s2MJ34tjwsUTrOUwWacy8oj1wHnU/6kkXoVoTI1CCkQ8HJpoPAgMBAAGjYzBhMB0GA1UdDgQWBBSn
    oVguVjy9LVNSKPX5sHtEroVJ6zAfBgNVHSMEGDAWgBSnoVguVjy9LVNSKPX5sHtEroVJ6zAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBBjANBgkq
    hkiG9w0BAQsFAAOCAQEAZqwAHaQ4AmIrJwW9zK4rsGE/Imtxso/kj+MtEWjROMvEknT/Ye/8a9E4UVnt9HLRy4QF21VNVckO2a2SWu0cbTbN99WNkDUHdSeL
    p5zE+Fz66cZt+NHMz/Jj64meDzIQbOfKtyHmnMPJnYVg80vJK1mpsgKdQLgqt1ZEGMHZwaDLT0ZjgCFMfs1pIa+3A2Ayh8Sq6ZLJiTrY6bnir61MZTn4yR8g
    LbMci5+Sv8WRVQuCOj92Fg+4Vs2C13+xtJj05idnd6aT1sWWooaiEERC0er5YV9brkVcMBuMb/4JEST2l+29MSEGeOCWlDI3dkfNVcqj9dhqETqoF6xhHk/B
    Yg==
    """#

    private static let untrustedCABase64 = #"""
    MIIDMTCCAhmgAwIBAgIUGobOoc/coApay3E8+VKKgyuJmmIwDQYJKoZIhvcNAQELBQAwHzEdMBsGA1UEAwwUUDEgVW50cnVzdGVkIFJvb3QgQ0EwIBcNMjYx
    MjI0MTcwMTMzWhgPMjEyNjExMzAxNzAxMzNaMB8xHTAbBgNVBAMMFFAxIFVudHJ1c3RlZCBSb290IENBMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKC
    AQEA2gJjQXZp6oTYoCKewWGK43aNVmzazUnAosCKWW/2d8KNhbEe8SNbh+PizCopA5dQEcUSGnCiBrxRh67j8F8mULdfO2dboR77t5xgRmaYTaPtW9u3HpLi
    7NnGflZii9iBpf9yNhf0fI6wn4+Twmn7dbvVk1UQToAW4u7GnLnc5Fkmqi8TS7+TumDhXuI8XBEwdTrqQgqwJMypn0ZlHR9TdcosGMI2Exv6M0KbuRcD0P1X
    OsT0rRcBT8+yViDCuELWxiZMUYyU4oilMAyt3QzGsiVRfsiCLpFIhtUMrEEgZj2OBWt7fui4+QQT/hzOdfL2NjamyDO+7NynUCJ2yK/4MQIDAQABo2MwYTAd
    BgNVHQ4EFgQU2L9s20rSAqSNM0iczWzbdMx4cwYwHwYDVR0jBBgwFoAU2L9s20rSAqSNM0iczWzbdMx4cwYwDwYDVR0TAQH/BAUwAwEB/zAOBgNVHQ8BAf8E
    BAMCAQYwDQYJKoZIhvcNAQELBQADggEBAFE6EBkwOizLGDpAFXQxryq3yWNylNK9vTtJHtX2uMhcwiPRQezL+ylk7tpgDrBSsVrASYJJLIhKsElOOqtIfTYX
    26aH7oGYuTfrzOTIGKbLb+d1ULX5a5oHfhjhf58U6oYppmQlk0ZyFdVbl3A3lYKB3bCI/w4M2GUvmkvwaA8DlgpjIaJUUcksPtHvICt7ZDt0ghUi5Y7bqz/n
    nZzcJFeie9+/8NBePPRl+jqmdCKNZP/9PDZTfSorgCk2iNhMo6fq4qUlyt0yL373P9KIvRbEwelfev2eHuSWqq9kkMJPmsKtv8FmvCvAXId+4d2LAJHEpJQ7
    myAQfjIjTFvKj50=
    """#

    private static let leafBase64 = #"""
    MIIDRjCCAi6gAwIBAgICEAEwDQYJKoZIhvcNAQELBQAwGjEYMBYGA1UEAwwPUDEgVGVzdCBSb290IENBMCAXDTI2MTIyNDE3MDMwN1oYDzIxMjYxMTMwMTcw
    MzA3WjAXMRUwEwYDVQQDDAxQMSBUZXN0IExlYWYwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEKAoIBAQCjzez0gWg4mHqwVGmPbmxPkGahUSnO3VZ/ek6g
    nuN+LhhhLrgL8miDe2RU0iFax0icPR0v4HgeO4+5Mif71HwyhEH9lnGRzr0K0O0FygR6EN8YajZPRmoUOOMYJyawssV/+HzUu7qELFQ/ei19N2v4cDnjLmAT
    fgr9e41tjwe64WRnYAwUIxQIN1GIQK07HxkeW/C793wVztNNIhmA4RNER593FSn+PsOYu/p9fqcnHaxy0YdGEZ3XhgeLswnmg58vMdv/e7zOOyryO0YI4MHC
    UTZRZjLfUi9j7XT8sBm89xNJJtCOpXs0Y+lcvNeOFIIb0PFkuSKRQhHzc1Qwkc5lAgMBAAGjgZYwgZMwCQYDVR0TBAIwADAOBgNVHQ8BAf8EBAMCBaAwNgYI
    KwYBBQUHAQEEKjAoMCYGCCsGAQUFBzABhhpodHRwOi8vMTI3LjAuMC4xOjk5OTkvb2NzcDAdBgNVHQ4EFgQUxRJcV12jZ2yUaDDq3Ztu+omahewwHwYDVR0j
    BBgwFoAUp6FYLlY8vS1TUij1+bB7RK6FSeswDQYJKoZIhvcNAQELBQADggEBAIW+iRKFZCVtBMT0IWjYSla/yOp0jyFtaySKFow3qEHBa3x29G4yki1+jHsP
    imydbC8oCvyltQ4PYzYM2pWkKvOI7axyEDJz5XgLNVrYZqat6sd0dSu1CLtrRTvlNz3Md2l5h4svVUKLvnRy+AJCDDIrItsEnMWNkU1VheG+93qzj8w4YEJt
    p/36pnFO0V9FW04x96tG64G31LiR42D2UCOiEVlTS3Y8KfEZ3tvtTqcexeEEo1SgCZKnXu+KZngGDQef/HJn0qoIzSuc3kjcq3BLgFpOvhrW/CvPjRBlQBwO
    /6jX3AG3yAkS+ETrzkqQo47uG3UWbQ1wF4/k2ak4GXE=
    """#

    private static let untrustedLeafBase64 = #"""
    MIIDSzCCAjOgAwIBAgICIAEwDQYJKoZIhvcNAQELBQAwHzEdMBsGA1UEAwwUUDEgVW50cnVzdGVkIFJvb3QgQ0EwIBcNMjYxMjI0MTcwMzA3WhgPMjEyNjEx
    MzAxNzAzMDdaMBcxFTATBgNVBAMMDFAxIFRlc3QgTGVhZjCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAKav/4EdyZmHWceTD2qBu1turUfkd+LE
    G9qAKamRbAGS/YSardl9IU/UEyxVSxBO2k6FiEr4Oazxj7rHLySbrFgvE68NjvHOvm0z9gM9xsbzjl49obKar5J4IhznSR9LK/BCs4uMSWvzgvqt8tATGHh1
    NLKslP9sNlcByMW0KkrE8yDMd8B2t6NflwG/clcPBw2VWJqgksVcLwqb5LbsY7MFbGRwRA1j/ZAZ6EfW5278wttLhPB/7SjUqHYt6Vr0ZydNPNV3WH9Hx8Eh
    /mg/hSdCoGyHSWaRGdAEzZGNgXra5pdT7o6E5vFCAnLJ7tkR0E5VcU4I8LONivVMzvyhrgUCAwEAAaOBljCBkzAJBgNVHRMEAjAAMA4GA1UdDwEB/wQEAwIF
    oDA2BggrBgEFBQcBAQQqMCgwJgYIKwYBBQUHMAGGGmh0dHA6Ly8xMjcuMC4wLjE6OTk5OS9vY3NwMB0GA1UdDgQWBBTN5CeQwYmKxkeX8jDWHmuI+67gRzAf
    BgNVHSMEGDAWgBTYv2zbStICpI0zSJzNbNt0zHhzBjANBgkqhkiG9w0BAQsFAAOCAQEApGZJJLGkrYPSdGgKVZTO90eKpe+reP9LixXv7eGyxuc1MPzwnt0F
    zBpk2Sy/aDUw53/KRuGELNSMPLdb0yfbGhpRM0FsXQm+DPgjoMD2rPtytNjLUUtkMaxpQ8L2RSxFpXG7J+4ECDjfg+WKImnY9b5N7HGDbA1Ms1s8f7AxHb2r
    bjwR6FcyBZtKABDNabRmsFqym6xxCOeKvpQzXIX5y6bs9h1gbtv2eQg6iHA1HN//PxzHaClHWJLkL0xZRt/cc6oKjIaGlcBjw519e9RFUmbxiCLEjL+AGHbf
    NLbVdHsomYG1pyEUazq93J7xKETD9fs86MTWV1tMLbuh6Ozgrw==
    """#

    private static let cmsTrustedBase64 = #"""
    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
    """#

    private static let cmsUntrustedBase64 = #"""
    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
    """#

    private static let ocspResponseBase64 = #"""
    MIIFCQoBAKCCBQIwggT+BgkrBgEFBQcwAQEEggTvMIIE6zCBnaEjMCExHzAdBgNVBAMMFlAxIFRlc3QgT0NTUCBSZXNwb25kZXIYDzIwMjYxMjI0MTcwMzA3
    WjBlMGMwOzAJBgUrDgMCGgUABBQPrHbqm3lV/E7e++o71PJlN34LyQQUp6FYLlY8vS1TUij1+bB7RK6FSesCAhABgAAYDzIwMjYxMjI0MTcwMzA3WqARGA8y
    MTI2MTEzMDE3MDMwN1owDQYJKoZIhvcNAQELBQADggEBAKyXe8zB6mn/DI9SD01J3gNpFhA4gIqkeDAMTTju9ySQqpglRfd2LCyDylIpfe3dLJ3Rsvf5advs
    qz55gr2yFUSTt5kMVCJyYKtGGVqPpMaqtWUb4eI9fEmCgdDY+eho+jXCVhodMSAM5O2ZL1n1lHTpSL8w0/wvT/CxuW/DQbBpDwCtQikU6wiq67nzpb/mJpYB
    TaMrKGlQzpEN4aEeQ+kyMgFuArepi5axMFV0fCZxv8vynYpDfSI2DyvS5TolSJRLhQepeKP1ZE7EIvaQ28XP4AH01PfV/lezhOFhvJ0bOkHaSDkYSRK8Tgxt
    obn2C8yisI0VpqHo68FretPxBUGgggMzMIIDLzCCAyswggIToAMCAQICAhACMA0GCSqGSIb3DQEBCwUAMBoxGDAWBgNVBAMMD1AxIFRlc3QgUm9vdCBDQTAg
    Fw0yNjEyMjQxNzAxMzNaGA8yMTI2MTEzMDE3MDEzM1owITEfMB0GA1UEAwwWUDEgVGVzdCBPQ1NQIFJlc3BvbmRlcjCCASIwDQYJKoZIhvcNAQEBBQADggEP
    ADCCAQoCggEBAL3+MTWPUmF7tfM2E8u8Z5prkkHbxRcLs3f05GRGRggduVwwrWRmE7Zj0No/cq/2JDpqBU0/+s0K94UCW/Vz6Pje032r6sEYsYH7WOBr6Ywo
    ilsHHnj2cCiFAfj/SChgUDX6AnZmYf6RDFGI/jUvpO9pK9M0I+RzmIXfTE+w2RUU6dyj8ei1r5OuslHY3jBaHxP35c9MkWT0oxQrv3DP0FMlqLC6SOlj6ZXq
    8Yjn/l5K2o/9jDGPrlLwyIG0RTHu2fD34QoGhWCorat5XSiSI6uOnr/KX1Xlq7osA2gpEWEaGWQ7MdmbC5YS5ixahD/vqD1lNS6dxZ3ruAJ5ckFWmpUCAwEA
    AaNyMHAwCQYDVR0TBAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwkwHQYDVR0OBBYEFP/nZL7M9/rauAbsZd+uG1ABbSBbMB8GA1Ud
    IwQYMBaAFKehWC5WPL0tU1Io9fmwe0SuhUnrMA0GCSqGSIb3DQEBCwUAA4IBAQBpd6EP9Dc9f/1A1ycmjgf2IwVjA+r0/IJnXQBRWRhfSQqC5YnH2gMymYq9
    8osDnye2IMw/ATODYhuCqzr7jY0uVWA/DFiWCx8/ZdsV9+Y1BzfQ8TfGuG7NGHmPUVeLc1eX3oNsOd6o/iLV9dAlLmrz9s3CpqonFvPceRuE99VAvEwRLnk8
    /PSaaOUHHDEdwUTzqpTJCUYXj8LR6Z+Tz0tgNUNQe4v0UqiW+nY77n4vtkj0Sr1P2evnNiVtug+e5YZE9qEj8cunwrY0AZkA8/yiHsFlGBxOz49N/mUIfOWc
    7xlWqxlvSyT3c80yaINIDurqKuvjL9G8FgScoeh1B8VL
    """#

    private static func decodeBase64(_ value: String) -> Data {
        Data(base64Encoded: value.filter { !$0.isWhitespace })!
    }

    private static func signedPayload(_ base64: String) throws -> CMSSignedDataContentInfo {
        let content = try CMSContentInfo.decode(fromDER: decodeBase64(base64))
        return try #require(content.payload as? CMSSignedDataContentInfo)
    }

    @Test("CMS_verify validates signer certificate chain")
    func cmsTrustChain() throws {
        let trustedCA = try Certificate.decode(fromDER: Self.decodeBase64(Self.trustedCABase64))
        let untrustedCA = try Certificate.decode(fromDER: Self.decodeBase64(Self.untrustedCABase64))
        let trustedStore = try CertificateTrustStore(certificates: [trustedCA])
        let wrongStore = try CertificateTrustStore(certificates: [untrustedCA])
        let emptyStore = try CertificateTrustStore()

        let signed = try Self.signedPayload(Self.cmsTrustedBase64)
        #expect(try signed.readPayload(trustStore: trustedStore) == Data("Hello P1 CMS".utf8))
        #expect(throws: CMSError.self) { try signed.readPayload(trustStore: wrongStore) }
        #expect(throws: CMSError.self) { try signed.readPayload(trustStore: emptyStore) }

        let signedByUntrusted = try Self.signedPayload(Self.cmsUntrustedBase64)
        #expect(throws: CMSError.self) { try signedByUntrusted.readPayload(trustStore: trustedStore) }
        #expect(try signedByUntrusted.readPayload(trustStore: wrongStore) == Data("Hello P1 CMS".utf8))

        // Duplicate trust anchors are harmless.
        try trustedStore.addCertificate(trustedCA)
        #expect(try signed.readPayload(trustStore: trustedStore) == Data("Hello P1 CMS".utf8))
    }

    @Test("CMS tampered content fails verification")
    func cmsTamperedContent() throws {
        let trustedCA = try Certificate.decode(fromDER: Self.decodeBase64(Self.trustedCABase64))
        let store = try CertificateTrustStore(certificates: [trustedCA])
        var der = Self.decodeBase64(Self.cmsTrustedBase64)
        // Flip the last byte, which is inside the signed content.
        der[der.count - 1] ^= 0x01
        let signed = try Self.signedPayload(der.base64EncodedString())
        #expect(throws: CMSError.self) { try signed.readPayload(trustStore: store) }
    }

    @Test("OCSP AIA URL is read from the leaf certificate")
    func ocspAIAFromLeaf() throws {
        let leaf = try Certificate.decode(fromDER: Self.decodeBase64(Self.leafBase64))
        let issuer = try Certificate.decode(fromDER: Self.decodeBase64(Self.trustedCABase64))
        #expect(OCSPClient.supportsOCSP(certificate: leaf))
        #expect(!OCSPClient.supportsOCSP(certificate: issuer))

        let request = try OCSPRequest(certificate: leaf, issuer: issuer)
        #expect(request.endpoint.absoluteString == "http://127.0.0.1:9999/ocsp")
        #expect(!request.requestDER.isEmpty)
    }

    @Test("OCSP response signature and status")
    func ocspResponseVerification() throws {
        let leaf = try Certificate.decode(fromDER: Self.decodeBase64(Self.leafBase64))
        let issuer = try Certificate.decode(fromDER: Self.decodeBase64(Self.trustedCABase64))
        let untrustedCA = try Certificate.decode(fromDER: Self.decodeBase64(Self.untrustedCABase64))
        let trustedStore = try CertificateTrustStore(certificates: [issuer])
        let wrongStore = try CertificateTrustStore(certificates: [untrustedCA])
        let responseDER = Self.decodeBase64(Self.ocspResponseBase64)

        let verified = try OCSPResponse(der: responseDER, cert: leaf, issuer: issuer, trustStore: trustedStore)
        #expect(verified.ocspStatus.certStatus == .good)
        #expect(verified.ocspStatus.serialNumber == "1001")
        #expect(verified.ocspStatus.thisUpdateDate != nil)
        #expect(verified.ocspStatus.nextUpdateDate != nil)
        #expect(verified.producedAt != nil)

        #expect(throws: OCSPError.responseSignatureVerificationFailed.self) {
            try OCSPResponse(der: responseDER, cert: leaf, issuer: issuer, trustStore: wrongStore)
        }
        // Without a trust store, only status parsing is performed.
        let unverified = try OCSPResponse(der: responseDER, cert: leaf, issuer: issuer)
        #expect(unverified.ocspStatus.certStatus == .good)
    }
}
