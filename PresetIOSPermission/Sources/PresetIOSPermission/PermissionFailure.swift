import Foundation

/// System authorization state, separate from errors in invoking an authorization request.
public enum PermissionStatus: String {
    case notDetermined, authorized, denied, restricted, unsupported, unknown
}

public struct PermissionState {
    public let permission: String
    public let status: PermissionStatus
}

public enum PermissionFailureReason: String {
    case notGranted, denied, restricted, unsupported, configurationMissing
    case invalidRequest, requestInProgress, unavailable, requestFailed, cancelled
}

public struct PermissionFailure: Error {
    public let reason: PermissionFailureReason
    public let permissions: [String]
    public let states: [PermissionState]
    public let message: String
}
