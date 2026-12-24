//
//  Pkcs12StoreTests.swift
//  OpenSSL-Swift
//
//  Created by 𝗠𝗮𝗿𝘁𝗶𝗻 𝗟𝗮𝘂 on 2025-07-09.
//

import Testing

@testable import OpenSSLSwift

#if canImport(FoundationEssentials)
    import FoundationEssentials
#else
    import Foundation
#endif

@Suite("Pkcs12Store Tests")
struct Pkcs12StoreTests {
    // Self-contained PKCS#12 fixture generated offline with OpenSSL 3.5:
    // RSA-2048 leaf "CN=P12 Test Leaf" signed by "CN=P12 Test Root CA",
    // with the root CA embedded in the CA bag. Test-only passphrase: "testpass".
    private static let fixtureBase64 = #"""
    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
    """#

    // Same key/cert/CA, exported with legacy PBE (PBE-SHA1-3DES / MAC SHA1).
    // OpenSSL's PKCS12_newpass() cannot repack PBES2 bags, so changePassword is
    // exercised against this format; see note in the changePassword test.
    private static let legacyPBEFixtureBase64 = #"""
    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
    """#

    private static let password = "testpass"

    private static func fixtureData() -> Data {
        decodeBase64(fixtureBase64)
    }

    private static func legacyPBEFixtureData() -> Data {
        decodeBase64(legacyPBEFixtureBase64)
    }

    private static func decodeBase64(_ value: String) -> Data {
        Data(base64Encoded: value.filter { !$0.isWhitespace })!
    }

    private func makeTempDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OpenSSLSwift-Pkcs12Tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("Load PKCS#12 from data")
    func loadFromData() throws {
        let data = Self.fixtureData()
        let store = try Pkcs12Store.load(data: data, password: Self.password)

        // Repeated access must hand out retained keys, not double-free the owned EVP_PKEY.
        for _ in 0 ..< 20 {
            let key = try #require(store.privateKey)
            #expect(key.keyType == .rsa)
        }

        let certificate = try #require(store.certificate)
        #expect(certificate.subjectName?.attributes.contains { $0.value == "P12 Test Leaf" } == true)
        #expect(certificate.issuerName?.attributes.contains { $0.value == "P12 Test Root CA" } == true)
        #expect(!certificate.isSelfSigned)

        let chain = try store.getCertificateChain()
        #expect(chain.count == 1)
        #expect(chain[0].isSelfSigned)
        #expect(chain[0].subjectName?.attributes.contains { $0.value == "P12 Test Root CA" } == true)

        #expect(throws: Pkcs12Error.self) {
            try Pkcs12Store.load(data: data, password: "wrongpass")
        }
    }

    @Test("Load PKCS#12 from file path and URL")
    func loadFromFile() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let file = dir.appendingPathComponent("fixture.p12")
        try Self.fixtureData().write(to: file)

        let byPath = try Pkcs12Store.load(atPath: file.path, password: Self.password)
        #expect(byPath.privateKey?.keyType == .rsa)
        #expect(byPath.certificate?.subjectName?.attributes.contains { $0.value == "P12 Test Leaf" } == true)

        let byURL = try Pkcs12Store.load(at: file, password: Self.password)
        #expect(byURL.privateKey?.keyType == .rsa)
        #expect(try byURL.getCertificateChain().count == 1)

        let missing = dir.appendingPathComponent("missing.p12")
        #expect(throws: (any Error).self) {
            try Pkcs12Store.load(atPath: missing.path, password: Self.password)
        }
        #expect(throws: (any Error).self) {
            try Pkcs12Store.load(at: missing, password: Self.password)
        }
    }

    @Test("Save PKCS#12 to URL and path round-trips")
    func saveAndReload() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try Pkcs12Store.load(data: Self.fixtureData(), password: Self.password)
        let byURL = dir.appendingPathComponent("saved-by-url.p12")
        let byPath = dir.appendingPathComponent("saved-by-path.p12")
        try store.save(to: byURL)
        try store.save(toPath: byPath.path)

        for file in [byURL, byPath] {
            let reloaded = try Pkcs12Store.load(at: file, password: Self.password)
            #expect(reloaded.privateKey?.keyType == .rsa)
            #expect(reloaded.certificate?.subjectName?.attributes.contains { $0.value == "P12 Test Leaf" } == true)
            #expect(try reloaded.getCertificateChain().count == 1)
        }

        let unwritable = dir.appendingPathComponent("nonexistent-dir/out.p12")
        #expect(throws: Pkcs12Error.self) {
            try store.save(to: unwritable)
        }
    }

    @Test("Change password and persist new password")
    func changePassword() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        // OpenSSL's PKCS12_newpass() fails with "unknown pbe algorithm" on PBES2
        // bags (the OpenSSL 3 default), so this test uses the legacy-PBE fixture.
        let store = try Pkcs12Store.load(data: Self.legacyPBEFixtureData(), password: Self.password)
        #expect(!store.changePassword("wrongpass", to: "newpass"))
        #expect(store.changePassword(Self.password, to: "newpass"))
        #expect(!store.changePassword(Self.password, to: "anotherpass"))

        let file = dir.appendingPathComponent("rekeyed.p12")
        try store.save(to: file)

        let reloaded = try Pkcs12Store.load(at: file, password: "newpass")
        #expect(reloaded.privateKey?.keyType == .rsa)
        #expect(try reloaded.getCertificateChain().count == 1)
        #expect(throws: Pkcs12Error.self) {
            try Pkcs12Store.load(at: file, password: Self.password)
        }
    }
}
