import Foundation

/// Thrown synchronously for the first unrecognized name. No callback follows.
public struct InvalidPermissionError: LocalizedError {
    public let permission: String

    public var errorDescription: String? { "Unsupported permission: \(permission)" }
}

/// One result per input position, including repeated names.
/// `granted` describes the requested authorization only. It says nothing about location data.
public struct PermissionReason {
    public let permission: String
    public let granted: Bool

    /// The scope when unavailable, otherwise the accuracy authorization.
    /// Request errors may instead be `configurationMissing`, `unavailable`,
    /// `requestInProgress`, `promptDeclined`, `requestFailed` or `cancelled`.
    public let reason: String

    /// Core Location scope at evaluation time, e.g. `authorizedWhenInUse`.
    public let authorizationStatus: String

    /// Core Location permission precision, e.g. `fullAccuracy`. No coordinates are read.
    public let accuracyAuthorization: String
}
