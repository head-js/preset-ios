import Foundation

/// Checks and requests only the foreground permissions explicitly supplied by the caller.
///
/// - `LOCATION.COARSE.WHEN_IN_USE` accepts reduced or full accuracy authorization.
/// - `LOCATION.FINE.WHEN_IN_USE` requires full accuracy authorization. It never falls back to COARSE.
///
/// The SDK ships default usage descriptions in `LocationUsage.plist`. The built app's Info.plist
/// must contain the corresponding entries for the prompts it uses. The temporary purpose key
/// is `PresetIOSPermission.requestTemporaryFullAccuracyAuthorization`. A package resource cannot replace the app's privacy declarations.
///
/// Both methods throw `InvalidPermissionError` on the calling thread for any other name,
/// without invoking callbacks. Otherwise exactly one callback runs on main, in input order,
/// including duplicates. A nonempty, fully granted batch goes to `onGranted`. All other
/// results go to `onDenied`, including an empty array for an empty input.
public final class PermissionController {
    private let location = LocationAuthorization()

    public init() {}

    /// Reads current authorization without prompting, checking configuration or cancelling a request.
    public func check(
        _ permissions: [String],
        onGranted: @escaping ([PermissionReason]) -> Void,
        onDenied: @escaping ([PermissionReason]) -> Void
    ) throws {
        let requirements = try permissions.map(LocationRequirement.init)
        permissionOnMain { [location] in
            let results = location.authorizationState().results(for: requirements)
            (allGranted(results) ? onGranted : onDenied)(results)
        }
    }

    /// Requests at most one prompt. An existing grant succeeds immediately. An initial
    /// reduced grant fails FINE. A later explicit FINE request can seek temporary full accuracy.
    /// Retaining the controller or token is optional. Only explicit cancellation cancels the call.
    @discardableResult
    public func request(
        _ permissions: [String],
        onGranted: @escaping ([PermissionReason]) -> Void,
        onDenied: @escaping ([PermissionReason]) -> Void
    ) throws -> PermissionCall {
        let requirements = try permissions.map(LocationRequirement.init)
        let token = PermissionCall()
        permissionOnMain { [location] in
            let operation = AuthorizationRequest(requirements, location: location, token: token) { results in
                (allGranted(results) ? onGranted : onDenied)(results)
            }
            token.bind { [weak operation] in permissionOnMain { operation?.cancel() } }
            operation.begin()
        }
        return token
    }
}

private func allGranted(_ results: [PermissionReason]) -> Bool {
    !results.isEmpty && results.allSatisfy(\.granted)
}

/// Main queue only. PermissionsKit's foreground handler is shared across controller instances.
private final class AuthorizationRequest {
    private static var active: AuthorizationRequest?

    private let requirements: [LocationRequirement]
    private let location: LocationAuthorization
    private let token: PermissionCall
    private var completion: (([PermissionReason]) -> Void)?

    init(_ requirements: [LocationRequirement], location: LocationAuthorization, token: PermissionCall,
         completion: @escaping ([PermissionReason]) -> Void) {
        self.requirements = requirements
        self.location = location
        self.token = token
        self.completion = completion
    }

    func begin() {
        guard completion != nil else { return } // Cancelled before the main queue ran.
        guard !requirements.isEmpty else { finish([]); return }

        let state = location.authorizationState()
        let results = state.results(for: requirements)
        guard !allGranted(results) else { finish(results); return }

        // Only a missing FINE grant on an already authorized scope can trigger an upgrade.
        let upgrade = state.hasForegroundAccess && state.accuracy == .reducedAccuracy &&
            requirements.contains(where: \.requiresFullAccuracy)
        guard state.scope == .notDetermined || upgrade else { finish(results); return }
        guard Self.active == nil else {
            finish(state.results(for: requirements, issue: "requestInProgress"))
            return
        }
        if let issue = location.requestIssue(temporaryFullAccuracy: upgrade) {
            finish(state.results(for: requirements, issue: issue))
            return
        }

        Self.active = self
        location.request(temporaryFullAccuracy: upgrade) { [weak self] issue in
            // Let PermissionsKit clear its static handler before callbacks can reenter.
            DispatchQueue.main.async {
                guard let self, Self.active === self else { return }
                Self.active = nil
                guard self.completion != nil else { return }
                let current = self.location.authorizationState()
                let failure = current.scope == .notDetermined ? "requestFailed" : issue
                self.finish(current.results(for: self.requirements, issue: failure))
            }
        }
    }

    func cancel() {
        // Keep the active slot until the real system completion, even after detaching callbacks.
        guard completion != nil else { return }
        finish(location.authorizationState().results(for: requirements, issue: "cancelled"))
    }

    private func finish(_ results: [PermissionReason]) {
        let callback = completion
        completion = nil
        token.disarm()
        callback?(results)
    }
}
