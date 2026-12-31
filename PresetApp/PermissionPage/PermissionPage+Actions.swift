import SwiftUI
import CoreLocation
import PresetAppDependencies

extension PermissionPage {
    enum Operation: String {
        case current, lastKnown
    }

    struct Scenario: Hashable {
        let operation: Operation
        let permission: String
    }

    final class Model: ObservableObject {
        @Published private(set) var results: [Scenario: String] = [:]
        @Published private(set) var pending: [Scenario: LocationRead] = [:]

        private let permission = PermissionController()
        private var lastManager = CLLocationManager()

        func read(_ scenario: Scenario) {
            guard pending[scenario] == nil else { return }
            let read = LocationRead()
            pending[scenario] = read
            results[scenario] = nil

            do {
                read.permissionCall = try permission.request([scenario.permission], onGranted: { [weak self, weak read] _ in
                    guard let self, let read, self.pending[scenario] === read else { return }
                    switch scenario.operation {
                    case .current:
                        read.requestCurrent { [weak self, weak read] result, manager in
                            guard let self, let read, self.pending[scenario] === read else { return }
                            if let manager { self.lastManager = manager }
                            self.finish(scenario, result)
                        }
                    case .lastKnown:
                        let result = self.lastManager.location.map(LocationRead.describe) ?? "暂无最近已知位置"
                        self.finish(scenario, result)
                    }
                }, onDenied: { [weak self, weak read] reasons in
                    guard let self, let read, self.pending[scenario] === read else { return }
                    self.finish(scenario, "未获得定位权限（\(reasons.first?.reason ?? "unknown")）")
                })
            } catch {
                finish(scenario, error.localizedDescription)
            }
        }

        private func finish(_ scenario: Scenario, _ result: String) {
            pending[scenario] = nil
            results[scenario] = result
        }

        func leave() {
            let reads = pending
            pending.removeAll()
            for read in reads.values { read.cancel() }
        }
    }
}
