/// Digest algorithms accepted by OpenSSL's `EVP_DigestSign` / `EVP_DigestVerify`.
public enum DigestAlgorithm: String, Sendable, CaseIterable {
    case sha224 = "SHA224"
    case sha256 = "SHA256"
    case sha384 = "SHA384"
    case sha512 = "SHA512"
    case sha1 = "SHA1"
}
