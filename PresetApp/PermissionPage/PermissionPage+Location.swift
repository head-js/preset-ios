import Foundation
import CoreLocation

extension PermissionPage.Model {
    /// Business path 1: a single system request. Never reads .location as a fallback.
    func readCurrentLocation(timeout: TimeInterval) {
        guard let id = currentID else { return }
        logCurrent("services.check registered; authorization already satisfied")
        queryLocationServices { [weak self] enabled in
            guard let self = self, self.currentID == id else { return }
            self.startCurrentLocation(timeout: timeout, servicesEnabled: enabled)
        }
    }

    private func startCurrentLocation(timeout: TimeInterval, servicesEnabled: Bool) {
        guard servicesEnabled else {
            currentResult = .empty("servicesDisabled", detail: "系统定位服务关闭；这与 app 授权是两个状态。")
            logCurrent("business.skipped reason=services_disabled")
            currentID = nil
            return
        }
        // A fresh manager separates this request's delegate callbacks from cancelled requests.
        // Retain it afterwards for the explicit last-known-property read.
        locationManager.delegate = nil
        locationManager = CLLocationManager()
        locationManager.delegate = self
        currentWaiting = true
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        currentResult = .empty("waiting")
        let id = currentID
        let deadline = DispatchWorkItem { [weak self] in
            guard let self = self, self.currentWaiting, self.currentID == id else { return }
            self.logCurrent("app.timeout reason=caller_configured_deadline; cancelling single request")
            self.locationManager.stopUpdatingLocation()
            self.currentWaiting = false
            self.currentID = nil
            self.currentDeadline = nil
            self.currentResult = .empty("timedOut")
        }
        currentDeadline = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout, execute: deadline)
        logCurrent("request.register api=requestLocation manager=new_retained_instance desiredAccuracyMeters=100; system chooses sensors")
        locationManager.requestLocation()
        logCurrent("request.registered")
    }

    /// Business path 2: read this retained manager's existing property. No active updates.
    func readLastKnownLocation() {
        guard currentID == nil else {
            lastKnownResult = .empty("requestInProgress", detail: "同一 manager 正在请求当前位置，请完成或取消后再读。")
            logLast("read.rejected reason=shared_manager_busy")
            lastID = nil
            return
        }
        guard let id = lastID else { return }
        queryLocationServices { [weak self] enabled in
            guard let self = self, self.lastID == id else { return }
            self.finishLastKnownRead(servicesEnabled: enabled)
        }
    }

    private func finishLastKnownRead(servicesEnabled: Bool) {
        defer { lastID = nil }
        guard servicesEnabled else {
            lastKnownResult = .empty("servicesDisabled")
            logLast("business.skipped reason=services_disabled")
            return
        }
        logLast("read.begin api=CLLocationManager.location; no requestLocation/startUpdatingLocation")
        guard let location = locationManager.location else {
            lastKnownResult = .empty("noCachedLocation", detail: "此 manager 没有已有位置；不启动定位填充缓存。")
            logLast("read.complete value=nil")
            return
        }
        lastKnownResult = makeResult(location, operation: "lastKnown", api: "CLLocationManager.location")
        logLast("read.complete status=\(lastKnownResult.status) timestamp=\(lastKnownResult.fields["time"] ?? "") ageSeconds=\(lastKnownResult.fields["ageSeconds"] ?? "")")
    }

    private func queryLocationServices(_ completion: @escaping (Bool) -> Void) {
        // Apple warns that this query can block the main thread. It reads a service switch,
        // never coordinates or authorization, and never starts location updates.
        DispatchQueue.global(qos: .userInitiated).async {
            let enabled = CLLocationManager.locationServicesEnabled()
            DispatchQueue.main.async { completion(enabled) }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager === locationManager else { return }
        refreshStatus()
        // The initial notification is observation only, never this call's authorization result.
        if currentID != nil { logCurrent("delegate.authorizationChanged \(authorization); observation_only") }
        if lastID != nil { logLast("delegate.authorizationChanged \(authorization); observation_only") }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard manager === locationManager, currentWaiting else { return }
        currentDeadline?.cancel()
        currentDeadline = nil
        currentWaiting = false
        currentID = nil
        logCurrent("delegate.didUpdateLocations count=\(locations.count)")
        guard let location = locations.max(by: { $0.timestamp < $1.timestamp }) else {
            currentResult = .empty("noResult")
            return
        }
        currentResult = makeResult(location, operation: "current", api: "CLLocationManager.requestLocation()")
        if let maxAge = currentMaxAge,
           currentResult.status == "success", Date().timeIntervalSince(location.timestamp) > maxAge {
            currentResult.status = "stale"
            currentResult.detail = "系统返回位置超过调用方设定的最大年龄；保留原始结果供检查，没有再次定位或回退。"
        }
        // No coordinates in diagnostics, including errors/cancellation.
        logCurrent("result status=\(currentResult.status) timestamp=\(currentResult.fields["time"] ?? "") ageSeconds=\(currentResult.fields["ageSeconds"] ?? "") horizontalAccuracyMeters=\(currentResult.fields["accuracyMeters"] ?? "")")
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard manager === locationManager, currentWaiting else { return }
        currentDeadline?.cancel()
        currentDeadline = nil
        currentWaiting = false
        currentID = nil
        let error = error as NSError
        logCurrent("delegate.didFailWithError domain=\(error.domain) code=\(error.code)")
        currentResult = .empty("systemError", detail: "\(error.domain)/\(error.code)")
    }

    private func makeResult(_ location: CLLocation, operation: String, api: String) -> PermissionPage.LocationResult {
        guard location.horizontalAccuracy >= 0, CLLocationCoordinate2DIsValid(location.coordinate) else {
            return .empty("invalidLocation", detail: "系统返回无效坐标或 horizontalAccuracy。")
        }
        let locale = Locale(identifier: "en_US_POSIX")
        let dateFormat = ISO8601DateFormatter()
        dateFormat.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let age = Date().timeIntervalSince(location.timestamp)
        let fields = [
            "latitude": String(format: "%.6f", locale: locale, location.coordinate.latitude),
            "longitude": String(format: "%.6f", locale: locale, location.coordinate.longitude),
            "accuracyMeters": String(format: "%.3f", locale: locale, location.horizontalAccuracy),
            "time": dateFormat.string(from: location.timestamp),
            "provider": "", "requestedProvider": "",
            "operation": operation,
            "ageSeconds": String(format: "%.3f", locale: locale, max(0, age)),
        ]
        var metadata = [
            "api": api, "iosService": "CoreLocation",
            "scope": locationManager.authorizationStatus == .authorizedAlways ? "always" : "whenInUse",
            "accuracyAuthorization": locationManager.accuracyAuthorization == .fullAccuracy ? "full" : "reduced",
            "timestampInFuture": age < 0 ? "true" : "false",
            "isSimulatedBySoftware": "", "isProducedByAccessory": "",
        ]
        if let source = location.sourceInformation {
            metadata["isSimulatedBySoftware"] = String(source.isSimulatedBySoftware)
            metadata["isProducedByAccessory"] = String(source.isProducedByAccessory)
        }
        return PermissionPage.LocationResult(status: "success", detail: "provider/requestedProvider 无 iOS 等价项，保留空字符串；来源元信息不代表 GPS/Wi-Fi/基站。年龄为读取时快照。", fields: fields, metadata: metadata)
    }
}

extension PermissionPage {
    struct LocationResult {
        var status: String
        var detail: String
        var fields: [String: String]
        var metadata: [String: String]

        static func empty(_ status: String, detail: String = "") -> LocationResult {
            LocationResult(status: status, detail: detail,
                fields: Dictionary(uniqueKeysWithValues: ["latitude", "longitude", "accuracyMeters", "time", "provider", "requestedProvider", "operation", "ageSeconds"].map { ($0, "") }),
                metadata: [:])
        }

        var json: String {
            let object: [String: Any] = ["status": status, "detail": detail, "fields": fields, "metadata": metadata]
            guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys]),
                  let string = String(data: data, encoding: .utf8) else { return "" }
            return string
        }
    }
}
