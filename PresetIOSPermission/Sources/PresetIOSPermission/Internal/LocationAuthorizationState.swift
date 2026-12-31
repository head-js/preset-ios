import CoreLocation

struct LocationRequirement {
    let name: String
    let requiresFullAccuracy: Bool

    init(_ name: String) throws {
        self.name = name
        switch name {
        case "LOCATION.COARSE.WHEN_IN_USE": requiresFullAccuracy = false
        case "LOCATION.FINE.WHEN_IN_USE": requiresFullAccuracy = true
        default: throw InvalidPermissionError(permission: name)
        }
    }
}

/// Read once per evaluation so all positions reflect the same authorization state.
struct LocationAuthorizationState {
    let scope: CLAuthorizationStatus
    let accuracy: CLAccuracyAuthorization

    var hasForegroundAccess: Bool {
        switch scope {
        case .authorizedWhenInUse, .authorizedAlways: return true
        default: return false
        }
    }

    private var scopeName: String {
        switch scope {
        case .notDetermined: return "notDetermined"
        case .restricted: return "restricted"
        case .denied: return "denied"
        case .authorizedWhenInUse: return "authorizedWhenInUse"
        case .authorizedAlways: return "authorizedAlways"
        @unknown default: return "unknown"
        }
    }

    private var accuracyName: String {
        switch accuracy {
        case .reducedAccuracy: return "reducedAccuracy"
        case .fullAccuracy: return "fullAccuracy"
        @unknown default: return "unknown"
        }
    }

    func results(for requirements: [LocationRequirement], issue: String? = nil) -> [PermissionReason] {
        requirements.map { item in
            let sufficient = accuracy == .fullAccuracy ||
                (!item.requiresFullAccuracy && accuracy == .reducedAccuracy)
            let granted = hasForegroundAccess && sufficient && issue != "cancelled"
            let state = hasForegroundAccess ? accuracyName : scopeName
            return PermissionReason(permission: item.name, granted: granted,
                                    reason: granted ? state : (issue ?? state),
                                    authorizationStatus: scopeName, accuracyAuthorization: accuracyName)
        }
    }
}
