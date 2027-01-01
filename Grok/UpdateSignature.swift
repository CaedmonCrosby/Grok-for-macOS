import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Signed-checksum rules for `Grok.app.zip`.
/// The release signs the SHA-256 digest of the zip with Ed25519.
enum UpdateSignature {
    static let archiveAssetName = "Grok.app.zip"
    static let signatureAssetName = "Grok.app.zip.sig"
    static let publicKeyResourceName = "update-signing-public-key"
    static let publicKeyResourceExtension = "txt"
    static let publicKeyByteCount = 32
    static let signatureByteCount = 64

    enum Failure: LocalizedError, Equatable {
        case missingPublicKey
        case invalidPublicKey
        case missingSignature
        case invalidSignature
        case archiveMismatch

        var errorDescription: String? {
            switch self {
            case .missingPublicKey:
                return "This copy of Grok for macOS cannot check update signatures, so the update was not installed."
            case .invalidPublicKey:
                return "The update signing key in this app is not valid, so the update was not installed."
            case .missingSignature:
                return "This update is not signed, so Grok for macOS did not install it."
            case .invalidSignature:
                return "The update signature is not valid, so Grok for macOS did not install it."
            case .archiveMismatch:
                return "The update file does not match its signature, so Grok for macOS did not install it."
            }
        }
    }

    /// Reads the first non-comment line and decodes a 32-byte Ed25519 public key.
    static func publicKeyData(from text: String) -> Data? {
        decodedLine(from: text, expectedCount: publicKeyByteCount)
    }

    /// Reads the first non-comment line and decodes a 64-byte Ed25519 signature.
    static func signatureData(from text: String) -> Data? {
        decodedLine(from: text, expectedCount: signatureByteCount)
    }

    static func hasPublicKey(_ text: String?) -> Bool {
        guard let text else { return false }
        return publicKeyData(from: text) != nil
    }

    #if canImport(CryptoKit)
    static func verify(archive: Data, signatureText: String, publicKeyText: String) throws {
        guard !publicKeyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Failure.missingPublicKey
        }
        guard let publicKeyBytes = publicKeyData(from: publicKeyText) else {
            throw Failure.invalidPublicKey
        }
        guard !signatureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Failure.missingSignature
        }
        guard let signatureBytes = signatureData(from: signatureText) else {
            throw Failure.invalidSignature
        }

        let publicKey: Curve25519.Signing.PublicKey
        do {
            publicKey = try Curve25519.Signing.PublicKey(rawRepresentation: publicKeyBytes)
        } catch {
            throw Failure.invalidPublicKey
        }

        let digest = Data(SHA256.hash(data: archive))
        guard publicKey.isValidSignature(signatureBytes, for: digest) else {
            throw Failure.archiveMismatch
        }
    }
    #endif

    private static func decodedLine(from text: String, expectedCount: Int) -> Data? {
        let line = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty && !$0.hasPrefix("#") }
        guard let line, let data = Data(base64Encoded: line), data.count == expectedCount else {
            return nil
        }
        return data
    }
}
