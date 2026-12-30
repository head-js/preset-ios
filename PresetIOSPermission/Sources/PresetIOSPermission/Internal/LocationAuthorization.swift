import Foundation
import CoreLocation
import UIKit
import PermissionsKit
import LocationPermission

/// Internal third-party adapter. No coordinate reads or business actions.
final class LocationAuthorization {
    private let permission = PermissionsKit.Permission.location(access: .whenInUse)
    private lazy var statusManager = CLLocationManager()

    func check() -> PermissionStatus {
        Self.whenInUseStatus(for: statusManager.authorizationStatus)
    }

    static func whenInUseStatus(for authorization: CLAuthorizationStatus) -> PermissionStatus {
        // Read a single system snapshot. PermissionsKit folds restricted and unknown into denied.
        switch authorization {
        case .authorizedWhenInUse, .authorizedAlways: return .authorized
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        case .restricted: return .restricted
        @unknown default: return .unknown
        }
    }

    /// Validate only when an actual system request is necessary, never during check().
    func requestIssue() -> (PermissionFailureReason, String)? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") as? String,
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return (.configurationMissing, "Missing NSLocationWhenInUseUsageDescription.")
        }
        guard UIApplication.shared.applicationState == .active else {
            return (.unavailable, "Location authorization requires an active app.")
        }
        return nil
    }

    func request(_ completion: @escaping () -> Void) {
        permission.request { completion() }
    }
}
