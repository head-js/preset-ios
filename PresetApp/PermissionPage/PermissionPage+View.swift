import SwiftUI

extension PermissionPage {
    struct View: SwiftUI.View {
        @ObservedObject var model: Model

        var body: some SwiftUI.View {
            List {
                locationButton("读取当前位置（模糊定位）", .current, "LOCATION.COARSE.WHEN_IN_USE")
                locationButton("读取当前位置（精确定位）", .current, "LOCATION.FINE.WHEN_IN_USE")
                locationButton("读取最近已知位置（模糊定位）", .lastKnown, "LOCATION.COARSE.WHEN_IN_USE")
                locationButton("读取最近已知位置（精确定位）", .lastKnown, "LOCATION.FINE.WHEN_IN_USE")
            }
            .listStyle(.insetGrouped)
            .onDisappear { model.leave() }
        }

        private func locationButton(_ title: String, _ operation: Operation, _ permission: String) -> some SwiftUI.View {
            let scenario = Scenario(operation: operation, permission: permission)
            let identifier = "location.\(operation.rawValue).\(permission)"
            return Section {
                Button(title) { model.read(scenario) }
                    .disabled(model.pending[scenario] != nil)
                    .accessibilityIdentifier(identifier)
                if let result = model.results[scenario] {
                    Text(result)
                        .font(.subheadline.monospacedDigit())
                        .textSelection(.enabled)
                        .accessibilityIdentifier(identifier + ".result")
                }
            }
        }
    }
}
