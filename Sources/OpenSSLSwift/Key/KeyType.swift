internal import OpenSSL

/// Cryptographic key algorithm and, for elliptic-curve keys, the curve name.
public enum KeyType: Equatable, Sendable {
    case rsa
    case rsaPSS
    case ec(curve: String?)
    case ed25519
    case ed448
    case x25519
    case x448
    case dsa
    case unknown(Int32)

    init(evpKey: OpaquePointer) {
        let id = EVP_PKEY_get_base_id(evpKey)
        switch id {
        case EVP_PKEY_RSA:
            self = .rsa
        case EVP_PKEY_RSA_PSS:
            self = .rsaPSS
        case EVP_PKEY_EC:
            self = .ec(curve: KeyIO.curveName(of: evpKey))
        case EVP_PKEY_ED25519:
            self = .ed25519
        case EVP_PKEY_ED448:
            self = .ed448
        case EVP_PKEY_X25519:
            self = .x25519
        case EVP_PKEY_X448:
            self = .x448
        case EVP_PKEY_DSA:
            self = .dsa
        default:
            self = .unknown(id)
        }
    }

    /// OpenSSL keygen algorithm name, or `nil` when the type cannot be generated.
    var keygenName: String? {
        switch self {
        case .rsa:
            return "RSA"
        case .rsaPSS:
            return "RSA-PSS"
        case .ec:
            return "EC"
        case .ed25519:
            return "ED25519"
        case .ed448:
            return "ED448"
        case .x25519:
            return "X25519"
        case .x448:
            return "X448"
        case .dsa, .unknown:
            return nil
        }
    }

    /// Whether keys of this type support `EVP_DigestSign` / `EVP_DigestVerify`.
    var supportsSigning: Bool {
        switch self {
        case .rsa, .rsaPSS, .ec, .ed25519, .ed448, .dsa:
            return true
        case .x25519, .x448, .unknown:
            return false
        }
    }

    /// Whether signing uses pure EdDSA (no pre-hash) instead of a digest algorithm.
    var isPureEdDSA: Bool {
        switch self {
        case .ed25519, .ed448:
            return true
        default:
            return false
        }
    }
}
