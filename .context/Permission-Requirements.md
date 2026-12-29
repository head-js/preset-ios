# iOS Permission 框架：选型、源码接入与跨平台演示需求

状态：需求交接，先进行综合选型和架构分析，不预设最终第三方库。

目标项目：`/Users/shuaizhexu/head-js/preset-ios`。

## 1. 用户目标与推进顺序

在 iOS 侧提供可复用、可通过 GitHub 源码依赖的 permission 框架，以和 Android 相同的业务功能验证通用授权回调。跨平台保留字段及语义对齐；不支持的业务字段返回空字符串。iOS 特有能力和状态必须根据 Apple 官方规范独立分析，不能机械照搬 Android。

推进顺序：

1. 先完成 iOS 生态综合选型、能力矩阵、接口与状态设计、GitHub 源码接入方案及验收计划，输出可审阅的结论。
2. 随后在本 thread 中推进实现：独立权限模块、app 业务演示、必要宿主配置和文档。
3. 构建并进行必要的人工验证，明确模拟器、真机、最低系统版本各自验证了什么。

本需求不能简化为“找一个权限弹窗库后直接接入”。第一阶段必须先把权限、业务动作、数据来源、读取方式和跨平台空值语义讲清楚。

## 2. 必须先阅读的上下文

Android 已完成的设计和经验：

- `/Users/shuaizhexu/head-js/preset-android/.context/SMS.md`
- `/Users/shuaizhexu/head-js/preset-android/.context/Location.md`
- `/Users/shuaizhexu/head-js/preset-android/permission/src/main/java/com/lisitede/preset/permission/PermissionController.kt`
- `/Users/shuaizhexu/head-js/preset-android/permission/src/main/java/com/lisitede/preset/permission/PermissionFailure.kt`
- `/Users/shuaizhexu/head-js/preset-android/app/src/main/java/com/lisitede/preset/preset/pages/DetailPageFragment.kt`

iOS 项目现状：

- `README.md`、`DEVELOPMENT.md`、适用的 `AGENTS.md` 和项目约定。
- `PresetDeviceInfo/Package.swift`：现有独立本地 Swift Package，仅参考目录和接入方式。
- `PresetApp/HomePage/HomePage.swift`、`HomePage+View.swift`：现有演示入口为 UIKit `UIHostingController` 承载 SwiftUI 页面。
- `.context/current-task.md` 是此前 Profile 登录任务的记录，不能覆盖它来记录本次任务，也不能把其中只针对 Profile 的变更范围当作本次权限需求的全局限制。

交接时检查到：工程 Swift 配置为 5.0，现有 package 的 tools-version 为 5.4；`DEVELOPMENT.md` 目标是 iOS >= 15.0，但工程与 `PresetDeviceInfo` 当前仍声明 15.5。文档记录使用 `/Applications/Xcode.app` 的 Xcode 27.2，通过 `PresetApp.xcworkspace` / `PresetApp` scheme 构建，模拟器为 iPhone 12 / iOS 17.0.1。后续需要现场核对有效环境，不能把文档版本当作已经重新验证的事实。

最低系统版本存在差异，必须在选型报告中明确影响和处理方案。不要为了新权限包而静默升级整个 app 的最低版本，也不要顺手改动现有设备信息库。

## 3. 不可突破的职责边界

### permission 核心只负责授权

- 查询系统当前权限状态。
- 在调用方显式请求时执行系统授权流程。
- 返回成功或失败回调，以及必要的结构化状态和失败原因。
- 已授权时直接成功；未授权且允许申请时发起申请；已拒绝或受限制时按系统实际能力返回。
- 处理请求并发、生命周期和资源释放。

权限库不读取短信、不读取坐标、不读取设备标识、不定义短信或位置业务 Repository，不主动执行业务操作。

权限成功回调只承诺所请求的授权条件满足，不承诺有业务数据。位置为空、定位失败、数据过旧等属于业务结果，不能伪装成 permission 回调失败。

### app 负责业务和演示

由调用方在成功回调中显式调用具体数据 API；失败回调展示原因。业务逻辑放在演示页面或其明确的页面业务代码中，参考 Android 的页面内组织方式，不为演示擅自创建独立的通用数据采集库。

现有 iOS app 可以继续使用其 SwiftUI 页面，但独立 permission 核心不得要求消费者使用 SwiftUI、Combine、特定 ViewModel 或某种导航框架。不要机械添加 Android 的 Context / Activity 参数；iOS 宿主参数应以系统实际需要为依据。

不得改动已有 `PresetDeviceInfo` 的数据获取逻辑和接口。不得把新 permission 包嵌入设备信息库。UTS 对接接口由调用方处理，本任务只负责 iOS 原生架构；如果包形式影响 UniApp X 原生消费，需说明兼容性，不设计 UTS 业务接口。

## 4. iOS 综合选型要求

必须调查官方规范和实际开源生态，再选择底层方案。Android 使用 XXPermissions 不代表 iOS 必须寻找同名库或引入 Kotlin Multiplatform。

至少覆盖：

- Apple 原生权限 API + 自己做薄封装，作为对照基线。
- PermissionsKit / 历史 SPPermissions 系列，核对当前仓库、发布版本、Package.swift、产品拆分及实际 API。
- 其他有依据的候选；可研究 delba/Permission、PermissionScope 的语法和历史设计，但若已停更或不兼容，应明确淘汰，不能为了凑数量引入。
- moko-permissions 的查询、请求、异常/回调和状态语义可作参考；必须评估 KMP 运行时及分发成本，不因 Android 曾学习它就默认引入。

每个有效候选至少比较：维护状态、许可证、最低 iOS / Swift / Xcode、SPM 源码依赖、UIKit/SwiftUI 耦合、状态表达、权限模块按需引入、主线程回调、并发与取消、生命周期、隐私声明和宿主配置、依赖体积与桥接成本。

输出推荐方案、固定版本或原生 API 基线、淘汰理由及资料日期。第三方库最新版可能提高最低系统或 Swift 要求，必须读对应 tag 的实际 manifest 和代码，不能只看仓库首页。

调查常见权限的可扩展性，例如定位、相机、麦克风、相册、通知、联系人、跟踪授权；本期演示范围仍是短信兼容与定位，不默认把这些权限全部实现并链接进宿主。

## 5. 权限接口和状态语义

对齐 Android 的语义，而不是逐字照抄类型名：

- `check`：只查状态，不发起授权弹窗，也不读取业务数据。
- `request`：调用方直接申请，不需要在外面先写 if；已授权立即成功，其他情况依据系统状态处理。
- 成功、失败是两个清晰的函数回调；每次调用仅有一次终态回调，回调在主线程执行。
- 多个请求权限必须全部满足才成功；部分通过如何汇总，要在方案中明确。
- 不将本地持久化的授权布尔值当作真实授权。返回前依照系统状态判断；从设置返回、冷启动后正确重新查询。
- 不尝试强制系统每次弹窗。iOS 拒绝后不能重新弹出的情况，返回真实状态；设置跳转由用户显式操作触发。

需分析并明确区分：尚未申请、已授权、用户拒绝、系统限制、不支持、配置缺失、申请进行中、请求无法发起/取消等情况。不要把 Android 的 `doNotAskAgain` 生硬映射成一个不真实的 iOS 布尔值。

定位授权需进一步分析：

- `authorizedWhenInUse` 与 `authorizedAlways` 的满足关系。
- `accuracyAuthorization` 的 reduced / full 与授权范围是不同维度。
- 只请求普通前台定位时，reduced accuracy 可能是合法成功结果，不能自动当作拒绝。
- 临时完整精度授权、Always 升级必须是显式能力；默认演示不自动升级到后台或完整精度。
- 系统定位服务关闭与 app 的授权状态要分别表达，不能简单混为用户拒绝。
- 初始 delegate 授权状态通知不能误当成用户本次申请的最终结果。
- Allow Once、设置返回、manager/delegate 生命周期、同类并发申请和终态去重均需分析。

宿主 usage description、必要 Info.plist key、隐私声明由 app 明确配置。不能为了让库工作就静默添加一组演示未使用的敏感权限说明。

## 6. GitHub 源码引入与包结构

必须支持从 GitHub 下载源码并编译消费的 iOS 生态接入方式。优先调查和设计 **Swift Package Manager**，与项目已有 package 组织方式相协调；如需其他方式，给出明确依据和维护成本。

方案至少说明：

1. 独立包目录和 library product，建议参考 `PresetDeviceInfo` 组织新的 `PresetPermission`，但不要依赖或修改设备信息库。
2. `Package.swift` 的 tools-version、platforms、products、targets、第三方依赖及按需模块。
3. Xcode 使用 GitHub Git URL + tag / revision 引入，以及 Swift Package 中声明远程依赖的例子。
4. 本地源码开发接入与远程 GitHub 接入的区别、版本固定和 `Package.resolved`。
5. 仓库边界：标准远程 SPM 依赖需要可发现的仓库根 manifest。若 package 只放在 monorepo 子目录，必须说明根 manifest 或未来独立仓库的方案，不能声称任意 GitHub 子目录链接都可直接作为 package URL。
6. 如果采用第三方库，传递依赖和许可证如何处理；避免重复打包第三方实现。
7. 核心对纯 Swift / UIKit / SwiftUI 调用方的支持，以及确有需要时的 Objective-C 或其他原生宿主桥接边界。

接入示例应区分真实地址和未发布的占位地址。本地 package 编译通过不能宣称 GitHub 远程依赖已验证。

本次需求包含发布结构与消费方式设计，不授权新建远程仓库、push、打远程 tag、上传商店或发布流水线；实际远程发布在另行明确要求后执行。

## 7. Android 对齐演示和空字符串约定

Android 本轮已验收的功能是短信读取演示，以及定位的“来源 × 读取方式”四组独立入口。iOS 要保留对应功能语义与字段矩阵，并准确报告本平台能力。

### 短信

- 调查普通 iOS app 在目标系统范围、常规公开 API / entitlement 条件下能否读取历史短信。
- 如果基线不支持，保留对齐的数据字段，业务值统一返回 `""`，页面明确说明不支持。
- 不生成假的短信行，不用 `null`、`"unsupported"` 或错误文字代替约定的数据空字符串。
- 另用状态/元信息说明“不支持”，不能让用户把它误认为手机没有短信或系统查询返回零条。
- 权限层遇到不支持的权限请求要明确失败/不支持，不能为了返回业务空字符串伪造授权成功或编造 iOS 的 `READ_SMS` 弹窗。
- 验证码自动填充、MessageUI 发短信、短信过滤扩展或有系统/地区/角色/entitlement 条件的新能力，不能冒充通用历史短信读取。条件性能力可列入报告，不默认扩大本期实现。

### 字段对齐规则

- 先从 Android 实现列出逐字段矩阵：字段名、数据语义、Android 来源、iOS 对应 API、支持条件、缺失时值。
- 本平台缺失或无法取得的数据字段按用户要求保留为 `""`。可用字段正常返回；不擅自用另一种标识或另一种数据来源补齐。
- 权限失败、平台不支持、系统无结果和业务异常应有各自状态；空字符串是数据表示规则，不是丢弃错误信息的理由。
- 不支持的 Android 专属来源字段保持空字符串。不能把 `CoreLocation`、GPS、IDFA 等名称或值填进去假装等价。
- 定位数值若需跨平台转为展示字符串，明确精度、时间格式、单位及空值规则；不要用 0 或 `(0,0)` 表示没有位置。
- OAID、通话历史等此前讨论过的能力可在能力矩阵中说明，当前不扩展修改已有设备信息库或新增未经要求的业务采集。

## 8. iOS 定位必须单独设计

Android 的四组入口是：fused 当前、fused 最近已知、network 当前、network 最近已知。它有两个独立维度：provider 与读取方式。

**iOS 不得为了凑成同样的 2×2，写两个假 provider 包装同一次 Core Location 调用。** 需先核实 Apple 公开 API 是否允许选择这些来源、是否能报告底层来源，然后明确“可对齐、不可对齐、需 iOS 专属入口”的边界。

### 两种读取方式仍应为独立业务接口

- 当前位置：研究 `CLLocationManager.requestLocation()` 的单次请求、delegate 成功/失败回调、准确度、取消和新鲜度语义。
- 最近已知位置：研究读取 `CLLocationManager.location` 的语义，单独提供只读已有位置的业务接口。没有已有位置时返回约定的空数据和明确状态，不隐式调用 `requestLocation()` 或 `startUpdatingLocation()` 填缓存。
- 核实新建 manager 与持有 manager 的差异，不承诺 iOS 的位置属性等价于 Android 按 provider 查询的全局缓存。
- 两类调用各自有明确按钮、结果和日志，不做自动回退、不隐藏在布尔参数后，也不以“取最快结果”为由并行采集多个来源。
- 系统单次请求本身能否采用历史结果、如何检查 `timestamp` 和 `horizontalAccuracy`，需要说明。若业务要限制年龄，应有显式规则，不能悄悄把旧数据宣传为新定位。

### iOS 特有的维度与生命周期

至少分析授权范围（When In Use / Always）、精度授权（reduced / full）、当前 / 已有位置、manager 生命周期、服务开关、定位不可用、无缓存、系统错误、应用主动超时和取消。

授权范围和精度授权是独立维度，不能混成 Android 的粗略/精确字符串。默认演示采用满足前台功能的最小权限；其他升级场景先列设计，不自动发起。

Apple 公共位置来源信息中如存在模拟位置、外部附件等字段，应说明其可用系统版本和真实含义，不将它推断为底层 GPS / Wi-Fi / 基站来源。对 Android 无等价项的 iOS 专属能力，可增加显式元信息或独立入口，先给出设计依据。

业务管理器要有清晰持有关系，避免局部 manager/delegate 释放导致“随机不回调”；相互影响的请求需要明确并发规则。时间限制依据 Apple API 和业务目标设计，不能直接复制 Android 的 30/35 秒数值或 10 分钟内部策略。

## 9. 演示页面、日志和组织方式

当前 iOS 没有同名 Android DetailPage，先在方案中确定独立的 Permission 演示页或现有 Home 的清晰入口。沿用现有 Page / Stage 约定，保护 Home 已有设备信息和 HTTP 行为，不重构登录、导航或设备信息模块。

页面至少展示权限检查、不经外部 if 的显式申请、短信兼容字段、iOS 实际支持的当前位置与最近已知位置操作。

每种读取操作分别显示：实际 API、请求的服务/来源、系统实际可报告的来源信息、定位时间、数据年龄、精度及授权精度。iOS 无法报告的 Android 字段保持 `""`，另行明确不支持原因。

日志按每次用户操作隔离，包含相对耗时、授权状态变化、请求注册、delegate 回调、系统错误域/代码、应用超时和取消原因，并提供复制方式。系统错误与应用取消要区分，坐标和短信正文不写入诊断日志，不自动上传。

## 10. 分阶段交付物与验收标准

### A. 先完成综合选型与设计

- 新建 `.context/Permission-Selection.md`：候选比较、版本与维护证据、官方依据、推荐和淘汰结论。
- 新建 `.context/Permission-Design.md`：模块边界、接口草案、状态机、Github/SPM 消费方案、跨平台字段矩阵、iOS 专属定位架构、变更范围和验收清单。
- 明确 iOS 15.0 目标与现有 15.5 配置差异，不跳过调查直接锁定依赖或大规模改业务代码。

### B. 随后实施

- 新增独立权限源码包，核心不绑定页面框架；原生或第三方底层按照选型结论实现。
- app 显式消费 package，在权限成功回调后执行页面业务。
- 当前定位与最近已知位置为两个独立方法和入口；真实 iOS 来源与缺失 Android 字段如实表达。
- 不支持字段返回 `""`；权限或业务状态仍能区分。
- 设置入口、精度升级等行为由用户明确触发。
- 更新必要宿主配置和使用文档，不引入未使用的权限能力或第三方服务。

### C. 构建与人工验收

- 按项目要求使用显式 `DEVELOPER_DIR`，通过 workspace/scheme 完整构建、安装、启动；不修改全局 `xcode-select`。
- 验证首次允许、拒绝后再次请求、已授权直接成功、从设置返回刷新、冷启动、多个请求、页面离开与资源释放。
- 验证 reduced accuracy 的合法前台授权；其他权限状态按本期实际支持范围验证。
- 分别验证当前位置成功/失败/取消、已有位置存在/不存在、旧位置年龄展示；确认无跨接口或跨来源自动调用。
- 短信及 Android 专属来源等不支持项保留字段并返回空字符串，同时有真实的不支持状态。
- 证明两条回调可供业务通用使用，不把位置读取加入 permission 包。
- 验证本地源码 package 接入，并列出远程 SPM 示例与尚未实际发布、验证的部分。
- 本期以构建和必要人工验证为主，不默认新增测试源码或测试依赖。模拟器的合成位置成功不能作为所有 iOS 真机定位可用的证明；未做的最低系统运行验证、真机验证、远程依赖解析须如实列出。

## 11. 不得重复的设计错误

1. 不能把“尽快拿到任意数据”当作需求，擅自添加来源回退、竞速或缓存替代。
2. 不能在方案阶段隐去“当前”与“最近已知”两种数据路径，直到真机不稳定才解释。
3. 不能把授权成功解释为一定能读到数据，也不能把数据为空解释为未授权。
4. 不能把平台字段缺失、系统未返回位置、用户拒绝混成同一个空值或成功回调。
5. 不能把 Apple 内部多传感器定位的结果伪装成一个可选择、可精确识别的 Android provider。
6. 不能把“源码保存在 GitHub”“本地 package 可以编译”“GitHub 远程 SPM 已可消费”混为一项已完成事实。
7. 不能为权限演示改动设备信息库、已有登录流程或引入不必要的 UI / KMP 运行时。

## 12. 调研起点（必须按当前版本继续核对）

这些链接是起点，不代表已完成 iOS 最终选型：

- [Apple：定位授权](https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services)
- [Apple：requestLocation](https://developer.apple.com/documentation/corelocation/cllocationmanager/requestlocation())
- [Apple：最近取得的位置属性](https://developer.apple.com/documentation/corelocation/cllocationmanager/location)
- [Apple：accuracyAuthorization](https://developer.apple.com/documentation/corelocation/cllocationmanager/accuracyauthorization)
- [Apple：位置来源信息](https://developer.apple.com/documentation/corelocation/cllocationsourceinformation)
- [Apple：向 app 添加 package 依赖](https://developer.apple.com/documentation/xcode/adding-package-dependencies-to-your-app)
- [Apple：发布 Swift Package](https://developer.apple.com/documentation/xcode/publishing-a-swift-package-with-xcode)
- [Swift Package Manager：manifest 与 Git 依赖](https://docs.swift.org/package-manager/PackageDescription/PackageDescription.html)
- [PermissionsKit](https://github.com/sparrowcode/PermissionsKit)
- [delba/Permission](https://github.com/delba/Permission)
- [PermissionScope](https://github.com/nickoneill/PermissionScope)
- [moko-permissions](https://github.com/icerockdev/moko-permissions)
