import Foundation

/// Retaining the token is optional. Only explicit cancel() cancels the call.
/// Cancellation cannot dismiss an iOS system prompt; its backend remains busy until it returns.
public final class PermissionCall {
    private let lock = NSLock()
    private var cancelled = false
    private var action: (() -> Void)?

    public func cancel() {
        lock.lock()
        guard !cancelled else { lock.unlock(); return }
        cancelled = true
        let callback = action
        action = nil
        lock.unlock()
        callback?()
    }

    func bind(_ action: @escaping () -> Void) {
        lock.lock()
        let runNow = cancelled
        if !runNow { self.action = action }
        lock.unlock()
        if runNow { action() }
    }

    func disarm() {
        lock.lock()
        action = nil
        lock.unlock()
    }
}

func permissionOnMain(_ action: @escaping () -> Void) {
    if Thread.isMainThread { action() } else { DispatchQueue.main.async(execute: action) }
}
