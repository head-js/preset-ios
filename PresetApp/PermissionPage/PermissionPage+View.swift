import SwiftUI

extension PermissionPage {
    struct View: SwiftUI.View {
        @ObservedObject var model: Model

        var body: some SwiftUI.View {
            List {
                Section(header: Text("权限基建验证")) {
                    TextField("字符串权限，逗号分隔", text: $model.identifiers)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .accessibilityIdentifier("permission.identifiers")
                }

                Section(header: Text("权限检查 · 只查询状态")) {
                    Button("检查权限（不弹窗）") { model.checkPermissions() }
                        .accessibilityIdentifier("permission.check")
                    Text("上次检查结果：\(model.checkResult)").accessibilityIdentifier("permission.check.result")
                    log(model.checkLog, identifier: "permission.check.log")
                }

                Section(header: Text("权限申请 · 显式请求授权")) {
                    Button("申请权限（无需外部 if）") { model.requestPermissions() }
                        .accessibilityIdentifier("permission.request")
                    Button("批量验证：location + sms（必须失败）") {
                        model.requestPermissions(names: ["location", "sms"])
                    }
                    Button("取消权限申请") { model.requestCall?.cancel() }
                    Text("上次申请结果：\(model.requestResult)").accessibilityIdentifier("permission.request.result")
                    log(model.requestLog, identifier: "permission.request.log")
                }

                Section(header: Text("系统状态")) {
                    Text(model.authorization).font(.footnote)
                    Button("重新查询状态") { model.refreshStatus() }
                    Button("打开系统设置（显式操作）") { model.openSettings() }
                }

                Section(header: Text("验证业务：iOS 当前位置")) {
                    Text("授权成功后由页面调用 requestLocation()。可能收到历史采样，按 timestamp 展示年龄；不读取已有位置作为回退。")
                        .font(.footnote)
                    TextField("应用等待上限（秒）", text: $model.timeoutSeconds).keyboardType(.decimalPad)
                    TextField("最大数据年龄（秒，空为不限制）", text: $model.maximumAgeSeconds).keyboardType(.decimalPad)
                    Button("请求当前位置") { model.requestCurrentLocation() }
                        .accessibilityIdentifier("location.current")
                    Button("取消当前位置") { model.cancelCurrent() }
                        .accessibilityIdentifier("location.cancel")
                    result(model.currentResult, identifier: "location.current.result")
                    log(model.currentLog, identifier: "location.current.log")
                }

                Section(header: Text("验证业务：iOS 最近已知位置")) {
                    Text("只读此页面持有的 CLLocationManager.location。每次当前位置请求创建独立 manager 并随后持有；此处读取最近持有的实例，属性可由系统更新，不保证等于上次回调。它不是 Android 按 provider 查询的全局缓存，无结果时不启动定位。")
                        .font(.footnote)
                    Button("读取最近已知位置") { model.requestLastKnownLocation() }
                        .accessibilityIdentifier("location.lastKnown")
                    result(model.lastKnownResult, identifier: "location.lastKnown.result")
                    log(model.lastKnownLog, identifier: "location.lastKnown.log")
                }

                Section(header: Text("短信兼容字段 · 平台不支持")) {
                    Text("普通 iOS app 不支持通用历史短信读取。以下是字段兼容对象，不是一条短信，也不表示手机中有零条短信。")
                        .font(.footnote)
                    Text("{\"id\":\"\",\"address\":\"\",\"body\":\"\",\"dateMillis\":\"\"}")
                        .font(.system(.caption, design: .monospaced))
                    Button("验证 sms 权限返回 unsupported") { model.requestPermissions(names: ["sms"]) }
                }

                Section(header: Text("Android 来源兼容 · 全部不支持")) {
                    ForEach(["fused/current", "fused/lastKnown", "network/current", "network/lastKnown"], id: \.self) { name in
                        Text("\(name)：unsupported")
                    }
                    Text("iOS 无公开 API 选择这些 Android provider。各项对齐字段均为 \"\"；实际 Core Location 操作仅在上方两个独立入口执行。")
                        .font(.footnote)
                    result(.empty("unsupported", detail: "Android provider 无 iOS 等价项。"), identifier: "location.android.unsupported")
                }
            }
            .listStyle(GroupedListStyle())
            .onAppear { model.refreshStatus() }
            .onDisappear { model.leave() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                model.refreshStatus()
            }
        }

        private func result(_ value: LocationResult, identifier: String) -> some SwiftUI.View {
            Text(value.json)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .accessibilityIdentifier(identifier)
        }

        private func log(_ text: String, identifier: String) -> some SwiftUI.View {
            VStack(alignment: .leading, spacing: 8) {
                Text(text.isEmpty ? "暂无日志" : text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .accessibilityIdentifier(identifier)
                Button("复制此组日志") { UIPasteboard.general.string = text }
                    .disabled(text.isEmpty)
            }
        }
    }
}
