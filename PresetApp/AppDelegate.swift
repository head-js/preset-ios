import UIKit

/// 构建与验证关键指令
///
/// - App、PresetDeviceInfo 和 PresetIOSPermission 的最低部署版本统一为 iOS 15.0。
///   若以后引入仅在更高系统版本可用的 API，必须用 #available 检查，并为 iOS 15 提供兼容处理。
///   最低版本构建与最低版本实际运行分别验收；目前尚未完成 iOS 15.0 的实际运行验证。
/// - 当前工具链：/Applications/Xcode.app，Xcode 27.2（27B52）。
///   使用命令行构建；每条命令显式设置 DEVELOPER_DIR，不修改全局 xcode-select。
/// - 模拟器验证环境：iPhone 12 + iOS 17.0.1（runtime 显示名称为 iOS 17.0）。
///   真机验证环境：iPhone 16e + iOS 27.2.1。运行系统版本不等于最低部署版本。
/// - 模拟器构建（通过 simctl list devices available 查询目标 UDID）：
///   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
///     xcodebuild -workspace PresetApp.xcworkspace -scheme PresetApp \
///     -configuration Debug -destination 'platform=iOS Simulator,id=<模拟器UDID>' \
///     -derivedDataPath /tmp/preset-debug-sim CODE_SIGNING_ALLOWED=NO build
/// - 真机构建（通过 devicectl list devices 查询 UDID，沿用工程已有开发团队和自动签名）：
///   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
///     xcodebuild -workspace PresetApp.xcworkspace -scheme PresetApp \
///     -configuration Debug -destination 'platform=iOS,id=<真机UDID>' \
///     -derivedDataPath /tmp/preset-debug-device -allowProvisioningUpdates build
/// - 真机安装、启动（需要设备已配对、开启开发者模式；启动时保持解锁）：
///   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
///     xcrun devicectl device install app --device '<真机UDID>' \
///     /tmp/preset-debug-device/Build/Products/Debug-iphoneos/PresetApp.app
///   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
///     xcrun devicectl device process launch --device '<真机UDID>' com.lisitede.preset.app
/// - 构建、安装、启动和功能验证分别记录；安装成功不等于启动成功。
///   冷启动后确认进入 Home 且进程持续运行，再验证 Permission 等页面；异常时抓取崩溃报告。
@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 用于验证系统 Launch Screen 与应用 Splash Screen 的交接。
        // Debug 和 Release 均保持系统 Launch Screen 2 秒。
        Thread.sleep(forTimeInterval: 2)

        return true
    }
}
