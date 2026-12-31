import Foundation
import CoreLocation
import UIKit
import PermissionsKit
import LocationPermission

struct LocationUsage {
    static let purposeKey = "PresetIOSPermission.requestTemporaryFullAccuracyAuthorization"

    static func hasDescription(temporaryFullAccuracy: Bool, lookup: (String) -> Any?) -> Bool {
        let description: String?
        if temporaryFullAccuracy {
            let entries = lookup("NSLocationTemporaryUsageDescriptionDictionary") as? [String: Any]
            description = entries?[purposeKey] as? String
        } else {
            description = lookup("NSLocationWhenInUseUsageDescription") as? String
        }
        return description?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }
}

/// All manager access is on main. PermissionsKit handles the initial foreground prompt.
final class LocationAuthorization {
    private lazy var permission = PermissionsKit.Permission.location(access: .whenInUse)
    private lazy var manager = CLLocationManager()

    func authorizationState() -> LocationAuthorizationState {
        LocationAuthorizationState(scope: manager.authorizationStatus, accuracy: manager.accuracyAuthorization)
    }

    func requestIssue(temporaryFullAccuracy: Bool) -> String? {
        guard LocationUsage.hasDescription(temporaryFullAccuracy: temporaryFullAccuracy,
                                           lookup: Bundle.main.object(forInfoDictionaryKey:)) else {
            return "configurationMissing"
        }
        guard UIApplication.shared.applicationState == .active else { return "unavailable" }
        return nil
    }

    func request(temporaryFullAccuracy: Bool, completion: @escaping (String?) -> Void) {
        guard temporaryFullAccuracy else {
            permission.request { completion(nil) }
            return
        }
        manager.requestTemporaryFullAccuracyAuthorization(withPurposeKey: LocationUsage.purposeKey) { error in
            guard let error else { completion(nil); return }
            completion((error as? CLError)?.code == .promptDeclined ? "promptDeclined" : "requestFailed")
        }
    }
}
