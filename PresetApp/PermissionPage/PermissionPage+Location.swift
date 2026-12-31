import Foundation
import CoreLocation
import PresetAppDependencies

extension PermissionPage {
    /// Each button owns its in-flight request. Only current reads start a location update.
    final class LocationRead: NSObject, CLLocationManagerDelegate {
        var permissionCall: PermissionCall?
        private var manager: CLLocationManager?
        private var deadline: DispatchWorkItem?
        private var completion: ((String, CLLocationManager?) -> Void)?

        func requestCurrent(completion: @escaping (String, CLLocationManager?) -> Void) {
            self.completion = completion
            let manager = CLLocationManager()
            self.manager = manager
            manager.delegate = self

            let deadline = DispatchWorkItem { [weak self] in
                self?.finish("获取当前位置超时")
            }
            self.deadline = deadline
            DispatchQueue.main.asyncAfter(deadline: .now() + 60, execute: deadline)
            manager.requestLocation()
        }

        func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
            guard manager === self.manager else { return }
            guard let location = locations.last else {
                finish("未获取到当前位置")
                return
            }
            finish(Self.describe(location), retaining: manager)
        }

        func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
            guard manager === self.manager else { return }
            finish("获取当前位置失败（\(error.localizedDescription)）")
        }

        private func finish(_ result: String, retaining manager: CLLocationManager? = nil) {
            let callback = completion
            stop()
            callback?(result, manager)
        }

        func cancel() {
            permissionCall?.cancel()
            stop()
        }

        private func stop() {
            deadline?.cancel()
            deadline = nil
            manager?.delegate = nil
            manager?.stopUpdatingLocation()
            manager = nil
            completion = nil
        }

        static func describe(_ location: CLLocation) -> String {
            guard CLLocationCoordinate2DIsValid(location.coordinate) else { return "位置坐标无效" }
            let latitude = String(format: "%.6f", location.coordinate.latitude)
            let longitude = String(format: "%.6f", location.coordinate.longitude)
            let time = location.timestamp.formatted(date: .numeric, time: .standard)
            return "纬度  \(latitude)\n经度  \(longitude)\n时间  \(time)"
        }
    }
}
