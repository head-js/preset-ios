import SwiftUI
import CoreLocation
import PresetAppDependencies

extension PermissionPage {
    /// Page-owned demonstration code. This is deliberately outside the permission package.
    final class Model: NSObject, ObservableObject, CLLocationManagerDelegate {
        @Published var identifiers = "location"
        @Published var checkResult = "尚未检查"
        @Published var checkLog = ""
        @Published var requestResult = "尚未申请"
        @Published var requestLog = ""
        @Published var authorization = ""
        @Published var currentResult = LocationResult.empty("idle")
        @Published var lastKnownResult = LocationResult.empty("idle")
        @Published var currentLog = ""
        @Published var lastKnownLog = ""
        @Published var timeoutSeconds = "60"
        @Published var maximumAgeSeconds = ""

        let permission = PermissionController()
        var locationManager = CLLocationManager()
        var requestCall: PermissionCall?
        var currentPermissionCall: PermissionCall?
        var lastPermissionCall: PermissionCall?
        var currentID: UUID?
        var lastID: UUID?
        var currentWaiting = false
        var currentDeadline: DispatchWorkItem?
        var currentMaxAge: TimeInterval?
        var checkStarted = ProcessInfo.processInfo.systemUptime
        var requestStarted = ProcessInfo.processInfo.systemUptime
        var currentStarted = ProcessInfo.processInfo.systemUptime
        var lastStarted = ProcessInfo.processInfo.systemUptime

        override init() {
            super.init()
            locationManager.delegate = self
        }

        deinit {
            currentDeadline?.cancel()
            locationManager.stopUpdatingLocation()
            locationManager.delegate = nil
        }

        func refreshStatus() {
            // Metadata only; does not read location or request authorization.
            let scope = locationManager.authorizationStatus
            authorization = "scope=\(scope.rawValue) (0 未申请 / 1 限制 / 2 拒绝 / 3 Always / 4 When In Use), accuracy=\(locationManager.accuracyAuthorization == .fullAccuracy ? "full" : "reduced")"
        }

        func checkPermissions() {
            checkStarted = ProcessInfo.processInfo.systemUptime
            checkLog = ""
            checkResult = "检查中"
            let keys = enteredPermissionKeys()
            logCheck("check.start keys=\(keys)")
            permission.check(keys, onSuccess: { [weak self] in
                guard let self = self else { return }
                self.checkResult = "authorized：检查时全部满足。没有申请权限或读取业务数据。"
                self.logCheck("check.success mainThread=\(Thread.isMainThread)")
                self.refreshStatus()
            }, onFailure: { [weak self] failure in
                guard let self = self else { return }
                self.checkResult = "\(failure.reason.rawValue)：\(failure.permissions.joined(separator: ", "))"
                self.logCheck(self.describe(failure))
                self.refreshStatus()
            })
        }

        func requestPermissions(names: [String]? = nil) {
            requestCall?.cancel()
            requestStarted = ProcessInfo.processInfo.systemUptime
            requestLog = ""
            requestResult = "申请中"
            let keys = names ?? enteredPermissionKeys()
            logRequest("request.start keys=\(keys)")
            requestCall = permission.request(keys, onSuccess: { [weak self] in
                guard let self = self else { return }
                self.requestResult = "authorized：全部满足。没有执行任何数据读取。"
                self.logRequest("request.success mainThread=\(Thread.isMainThread)")
                self.refreshStatus()
            }, onFailure: { [weak self] failure in
                guard let self = self else { return }
                self.requestResult = "\(failure.reason.rawValue)：\(failure.permissions.joined(separator: ", "))"
                self.logRequest(self.describe(failure))
                self.refreshStatus()
            })
        }

        private func enteredPermissionKeys() -> [String] {
            identifiers.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        }

        private func logCheck(_ text: String) {
            checkLog += elapsed(since: checkStarted) + " " + text + "\n"
        }

        private func logRequest(_ text: String) {
            requestLog += elapsed(since: requestStarted) + " " + text + "\n"
        }

        func describe(_ failure: PermissionFailure) -> String {
            let states = failure.states.map { "\($0.permission)=\($0.status.rawValue)" }.joined(separator: "; ")
            return "failure reason=\(failure.reason.rawValue) \(states) \(failure.message) mainThread=\(Thread.isMainThread)"
        }

        func requestCurrentLocation() {
            guard currentID == nil else {
                logCurrent("request.rejected reason=business_request_in_progress")
                return
            }
            guard lastID == nil else {
                currentResult = .empty("requestInProgress", detail: "已有位置读取正在进行。")
                return
            }
            guard let timeout = Double(timeoutSeconds), timeout.isFinite, timeout > 0 else {
                currentResult = .empty("invalidInput", detail: "应用等待上限必须为正数秒。")
                return
            }
            let ageText = maximumAgeSeconds.trimmingCharacters(in: .whitespacesAndNewlines)
            let maxAge = ageText.isEmpty ? nil : Double(ageText)
            guard ageText.isEmpty || (maxAge != nil && maxAge!.isFinite && maxAge! >= 0) else {
                currentResult = .empty("invalidInput", detail: "最大数据年龄必须为空或非负秒数。")
                return
            }
            let id = UUID()
            currentID = id
            currentStarted = ProcessInfo.processInfo.systemUptime
            currentLog = ""
            currentResult = .empty("authorizing")
            currentMaxAge = maxAge
            refreshStatus()
            logCurrent("operation.start id=\(id) api=CLLocationManager.requestLocation service=CoreLocation maxAgeSeconds=\(ageText.isEmpty ? "unlimited" : ageText) appDeadlineSeconds=\(timeout)")
            logCurrent("authorization.before \(authorization)")
            currentPermissionCall = permission.request(["location"], onSuccess: { [weak self] in
                guard let self = self, self.currentID == id else { return }
                self.logCurrent("permission.success; caller explicitly starts business API")
                self.readCurrentLocation(timeout: timeout)
            }, onFailure: { [weak self] failure in
                guard let self = self, self.currentID == id else { return }
                self.logCurrent(self.describe(failure))
                self.currentResult = .empty("permissionFailure", detail: failure.reason.rawValue)
                self.currentID = nil
            })
        }

        func requestLastKnownLocation() {
            guard lastID == nil else { return }
            let id = UUID()
            lastID = id
            lastStarted = ProcessInfo.processInfo.systemUptime
            lastKnownLog = ""
            lastKnownResult = .empty("authorizing")
            refreshStatus()
            logLast("operation.start id=\(id) api=CLLocationManager.location service=CoreLocation readOnly=true")
            lastPermissionCall = permission.request(["location"], onSuccess: { [weak self] in
                guard let self = self, self.lastID == id else { return }
                self.logLast("permission.success; caller explicitly reads existing property")
                self.readLastKnownLocation()
            }, onFailure: { [weak self] failure in
                guard let self = self, self.lastID == id else { return }
                self.logLast(self.describe(failure))
                self.lastKnownResult = .empty("permissionFailure", detail: failure.reason.rawValue)
                self.lastID = nil
            })
        }

        func cancelCurrent(reason: String = "user_cancelled") {
            guard currentID != nil else { return }
            logCurrent("app.cancel reason=\(reason)")
            currentID = nil
            currentPermissionCall?.cancel()
            currentPermissionCall = nil
            if currentWaiting { locationManager.stopUpdatingLocation() }
            currentWaiting = false
            currentDeadline?.cancel()
            currentDeadline = nil
            currentResult = .empty("cancelled", detail: reason)
        }

        func leave() {
            requestCall?.cancel()
            cancelCurrent(reason: "page_disappeared")
            lastID = nil
            lastPermissionCall?.cancel()
            lastPermissionCall = nil
        }

        func openSettings() {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        }

        func logCurrent(_ text: String) {
            currentLog += elapsed(since: currentStarted) + " " + text + "\n"
        }

        func logLast(_ text: String) {
            lastKnownLog += elapsed(since: lastStarted) + " " + text + "\n"
        }

        private func elapsed(since start: TimeInterval) -> String {
            String(format: "+%.3fs", ProcessInfo.processInfo.systemUptime - start)
        }
    }
}
