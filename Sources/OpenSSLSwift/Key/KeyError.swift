public enum KeyError: Error, Equatable, Sendable {
    case invalidDERData
    case invalidPEMDocument
    case unsupportedKeyType
    case unsupportedOperation
    case invalidKeySize
    case keyGenerationFailed
    case keyExportFailed
    case signingFailed
    case verificationFailed
}
