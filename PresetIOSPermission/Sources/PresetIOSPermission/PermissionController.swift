import Foundation

/// Both check and request accept the exact name `location.whenInUse`.
/// Always authorization also satisfies this condition. Neither `location` nor
/// `location.always` is a supported permission name.
/// Success means every requested authorization condition is satisfied, never that data exists.
/// Both terminal callbacks run once on main. The controller does not need to be retained.
public final class PermissionController {
    public init() {}

    /// Query only: no prompt, request configuration validation, or active-request cancellation.
    public func check(
        _ permissions: [String],
        onSuccess: @escaping () -> Void,
        onFailure: @escaping (PermissionFailure) -> Void
    ) {
        permissionOnMain {
            let names = normalized(permissions)
            guard valid(names) else { onFailure(failure(.invalidRequest, names: names)); return }
            let states = AuthorizationStore.states(names)
            if states.allSatisfy({ $0.status == .authorized }) { onSuccess() }
            else {
                let reason: PermissionFailureReason = states.contains { $0.status == .unsupported } ? .unsupported : .notGranted
                onFailure(failure(reason, names: names, states: states))
            }
        }
    }

    /// Request explicitly; already-authorized calls succeed without showing a prompt.
    /// Cancellation is opt-in and logical: it cannot dismiss an iOS system prompt.
    @discardableResult
    public func request(
        _ permissions: [String],
        onSuccess: @escaping () -> Void,
        onFailure: @escaping (PermissionFailure) -> Void
    ) -> PermissionCall {
        let token = PermissionCall()
        permissionOnMain {
            let operation = AuthorizationRequest(names: normalized(permissions), token: token,
                                                 onSuccess: onSuccess, onFailure: onFailure)
            token.bind { [weak operation] in permissionOnMain { operation?.cancel() } }
            operation.begin()
        }
        return token
    }
}

private func normalized(_ names: [String]) -> [String] {
    var seen = Set<String>()
    return names.filter { seen.insert($0).inserted }
}

private func valid(_ names: [String]) -> Bool {
    !names.isEmpty && !names.contains { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

private func failure(_ reason: PermissionFailureReason, names: [String],
                     states: [PermissionState] = [], message: String = "") -> PermissionFailure {
    let granted = Set(states.filter { $0.status == .authorized }.map(\.permission))
    return PermissionFailure(reason: reason, permissions: names.filter { !granted.contains($0) },
                             states: states, message: message)
}

/// Main-queue-only authorization resources; never stores pages, UI objects, or business data.
private enum AuthorizationStore {
    static let location = LocationAuthorization()
    // PermissionsKit uses a static location handler. Keep ownership until the real callback,
    // including after logical cancellation, so another request cannot overwrite that handler.
    static var active: AuthorizationRequest?

    static func states(_ names: [String]) -> [PermissionState] {
        names.map { name in
            PermissionState(permission: name, status: name == "location.whenInUse" ? location.check() : .unsupported)
        }
    }

    static func release(_ request: AuthorizationRequest) {
        if active === request { active = nil }
    }
}

private final class AuthorizationRequest {
    private let names: [String]
    private let token: PermissionCall
    private var onSuccess: (() -> Void)?
    private var onFailure: ((PermissionFailure) -> Void)?
    private var states: [PermissionState] = []
    private var prompted = false
    private var backendPending = false
    private var completed = false

    init(names: [String], token: PermissionCall, onSuccess: @escaping () -> Void,
         onFailure: @escaping (PermissionFailure) -> Void) {
        self.names = names
        self.token = token
        self.onSuccess = onSuccess
        self.onFailure = onFailure
    }

    func begin() {
        guard !completed else { return }
        guard valid(names) else { fail(.invalidRequest); return }
        evaluate()
    }

    private func evaluate() {
        guard !completed else { return }
        states = AuthorizationStore.states(names)
        if states.allSatisfy({ $0.status == .authorized }) { finish(nil); return }
        // Preflight the entire batch before prompting. A partial grant never means success.
        if let blocked = states.first(where: { $0.status != .authorized && $0.status != .notDetermined }) {
            switch blocked.status {
            case .denied: fail(.denied)
            case .restricted: fail(.restricted)
            case .unsupported: fail(.unsupported)
            default: fail(.requestFailed)
            }
            return
        }
        guard !prompted else {
            fail(.requestFailed, message: "Backend completed without resolving authorization.")
            return
        }
        guard AuthorizationStore.active == nil else { fail(.requestInProgress); return }
        if let issue = AuthorizationStore.location.requestIssue() {
            fail(issue.0, message: issue.1)
            return
        }
        AuthorizationStore.active = self
        prompted = true
        backendPending = true
        let once = CompletionFlag()
        AuthorizationStore.location.request { [weak self] in
            // Wait one main-queue turn for PermissionsKit to release its static handler
            // before allowing user callbacks to reenter request().
            DispatchQueue.main.async {
                guard !once.completed else { return }
                once.completed = true
                guard let self = self else { return }
                self.backendPending = false
                if self.completed { AuthorizationStore.release(self) }
                else { self.evaluate() } // Requery real state, not a persisted boolean.
            }
        }
    }

    func cancel() { fail(.cancelled, message: "Cancelled by caller.") }

    private func fail(_ reason: PermissionFailureReason, message: String = "") {
        finish(failure(reason, names: names, states: states, message: message))
    }

    private func finish(_ failure: PermissionFailure?) {
        guard !completed else { return }
        completed = true
        token.disarm()
        if !backendPending { AuthorizationStore.release(self) }
        let success = onSuccess
        let failed = onFailure
        onSuccess = nil
        onFailure = nil
        if let failure = failure { failed?(failure) } else { success?() }
    }
}

private final class CompletionFlag { var completed = false }
