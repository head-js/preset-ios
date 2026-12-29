# GitHub 源码发布、SwiftPM 与单仓库多库

更新于 2026-12-29。PresetApp 已通过 SwiftPM 从 GitHub 引入 [`0.0.1`](https://github.com/head-js/preset-ios/tree/0.0.1) 的 `PresetIOSPermission`。**App 使用哪个版本，由 [PresetApp/Dependencies/Package.swift](../PresetApp/Dependencies/Package.swift) 里的 `exact` 指定。** 原生接入与真机启动已验证，UniAppX 本地构建待验证。

> **生产红线：UniAppX 仅允许本地构建和验收。** 本项目禁止使用 UniAppX 云打包。不得配置、触发或建议云打包，也不得将其列为验收项或本地构建失败时的备用方案。违反该约束按严重生产事故处理。

## 1. 当前发布决策

本阶段采用 GitHub + 标准 Git SwiftPM，保留单仓库多库结构，暂时共享仓库版本。使用方按需选择 library product。同一个 App 中，来自这个包的所有 product 使用同一个版本。各库独立选版已暂缓，不纳入本阶段验收。

- **版本发布**仅依据远程语义版本 Tag 及其指向的提交。该提交应包含仓库根目录的 `Package.swift` 和对应源码。分支名称、默认分支和合并状态均与版本发布无关，无需切换或合并分支。
- **本地开发**在 Xcode 打开 `PresetApp.xcworkspace`，选择 `PresetApp` scheme 和 iPhone 真机或模拟器。App 通过本地包 `PresetAppDependencies` 引入 GitHub 上的 Permission。`PresetDeviceInfo` 保持独立本地引用。
- **部署目标**固定为 iOS 15.0。App、库和 UniAppX 本地接入配置均遵守此要求。
- **本次范围**根包仅导出 `PresetIOSPermission`。真机安装限于指定的 iPhone 16e，不涉及上架或向其他真机分发。
- **接入验证**原生 App 与 UniAppX 分别验收。UniAppX 仍需使用本机工具链，从 GitHub 按 Tag 解析依赖并在本机编译。

当前仅记录方案及检查结果。本文不授权创建仓库、推送代码、创建远程 Tag 或配置发布流水线。

### Android / JitPack 的参考价值

参考文档：[JitPack.md](../../preset-android/.context/JitPack.md)。

Android 选择 JitPack 的出发点是 GitHub 集成好、维护者能自主发版、接入步骤少。iOS 应对齐这种发布与消费体验，而不是默认增加公共中心提交、审批、自建服务器、手工下载或二进制发布等前提。

JitPack 接收 Git 仓库及 Tag / commit，构建后提供 Maven 格式的产物和依赖元数据。使用方通过 Gradle 引入。它与标准 Git SwiftPM 的一个区别是：前者在 JitPack 构建，后者下载源码并在使用方的 Xcode 工具链中构建。这种构建位置差异本身不违反上述核心需求。

用户对 Maven Central 审批、发布效率的评价是选型背景；不据此泛化断言所有活跃 Android 库的实际分发比例。

## 2. 命名与版本规范

| 概念 | 约定或当前事实 |
| --- | --- |
| GitHub 组织与仓库 | `head-js/preset-ios` |
| 仓库 HTTPS 地址 | `https://github.com/head-js/preset-ios.git` |
| Permission 源码目录 | `PresetIOSPermission/` |
| Permission Swift 模块 | `PresetIOSPermission` |
| Permission library product | `PresetIOSPermission` |
| 直接使用发布库的模块 | `import PresetIOSPermission` |
| PresetApp 权限页面 | `import PresetAppDependencies`，通过本地模块使用权限类型 |
| 对应 Android 命名空间 | `com.lisitede.preset.android.permission` |
| SwiftPM 版本 | 同一 Git 包的所有 product 共享语义版本，当前 Tag 为 `0.0.1` |
| App 版本 | `0.0.1 (1)`。版本号来自 `MARKETING_VERSION`，括号内的构建号来自 `CURRENT_PROJECT_VERSION`。SwiftPM 按 Git Tag 选版，构建号不参与解析。 |

需要遵守的边界：

- 当前开发、发布结构以同一个 `preset-ios` 仓库为前提，不擅自拆成多个发布仓库。
- 本次不修改 App 名称、标识或 DeviceInfo 的命名与实现；App 仍为 `PresetApp`，现有 DeviceInfo 模块仍为 `PresetDeviceInfo`。
- 根清单本次仅导出 Permission，无需导出 DeviceInfo 或构建整个 App。
- 验证远程接入时，Permission 必须来自对应 Tag 的 SwiftPM checkout。检查编译日志中的源码路径，排除本地根包覆盖或依赖替换。
- Android 的 `z-build-info` 是 JitPack 产物映射的实测变通措施，不是 iOS 发布要求。

### 关于 `permission-0.0.1`

用户已明确澄清：这个前缀是 Android / JitPack 坐标处理背景，不是必须移植到 iOS 的跨平台规范。iOS 使用普通数字版本 `0.0.1` 完全可以。

Git Tag、库版本、依赖身份是不同概念。给 Tag 增加库名前缀，并不会自动让 SwiftPM 产生独立包身份。反过来，移除前缀也不会解决同仓库多库的独立选版问题。若未来仍使用带前缀 Tag 来区分发布提交，应作为发布流程选择说明，不能再次把它当作用户的硬性命名要求。

## 3. 分清交付内容、依赖管理与托管构建

| 层次 | 职责 | 例子 |
| --- | --- | --- |
| 交付内容或格式 | 提供源码或编译产物 | Swift 源码、XCFramework |
| 包与依赖管理 | 表达包身份、版本、依赖并组织获取和构建 | Swift Package / SwiftPM、CocoaPods、Carthage |
| 托管与构建 | 托管源码、执行构建、保存发布产物 | GitHub、GitHub Actions、GitHub Releases |
| 包服务 | 提供包归档、元数据与下载协议 | Swift Package Registry 服务 |

- XCFramework 包含不同平台、架构的库变体，例如 iOS 真机与模拟器；不是业务版本号意义上的多个版本。
- Swift Package 是包；Swift Package Manager（SwiftPM / SPM）是管理工具。
- Swift Package 可以交付源码，也可以通过 `binaryTarget` 引用远程 XCFramework 压缩包并声明校验值。
- “XCFramework 还是 Swift Package”不是有效的二选一。两者可以组合使用。
- GitHub Releases 保存文件，但单独提供下载链接不等于已经实现包管理消费、依赖解析和版本选择。
- Swift Package Index 主要用于发现包；Tuist / Bazel 等构建工具也不能直接当成独立包发布机制。

## 4. 标准 Git SwiftPM 能做到什么

### 4.1 满足 GitHub 直接源码消费

维护者在 GitHub 仓库根目录提供 `Package.swift`，提交源码并打语义版本 Tag。使用方添加仓库 URL 和版本，由 SwiftPM 下载并编译源码，不需要先上传公共包中心，不要求预编译 XCFramework。

根清单可以导出多个 library product。使用方按需选择 Permission 或其他库；库之间不必建立业务依赖。按需选择不意味着下载时只获取某个源码子目录。

`0.0.1` 的实际结构如下。根包名为 `PresetIOS`，仅导出 `PresetIOSPermission`。

```text
preset-ios/
├── Package.swift
├── PresetIOSPermission/Sources/PresetIOSPermission/
├── PresetDeviceInfo/Package.swift
├── PresetApp.xcodeproj/
└── PresetApp.xcworkspace/
```

### 4.2 不支持同一 Git 包中的 product 分别选版

标准 Git SwiftPM 的版本约束作用于 package。一个 Git 包中的多个 product 来自同一个解析后的版本或提交。

| 同一 App 的消费要求 | 标准 Git SwiftPM 单包多 product |
| --- | --- |
| 两个库均取仓库 `0.0.1` | 支持 |
| 两个库均取仓库 `0.0.2` | 支持 |
| Permission 取仓库 `0.0.2`，DeviceInfo 取仓库 `0.0.1` | 不支持 |

上表假设两个 product 均已导出。前两种组合符合当前共享版本决策，第三种仅用于说明 SwiftPM 的限制。

只修改 Permission 后发布仓库 `0.0.2`，不会强迫所有用户升级：固定 `0.0.1` 的用户可以保持旧版。但是，同一 App 若升级该包，所选 product 都取自同一个新提交。即使某个库的源码未变化，也没有获得分别锁定版本的能力。

以下做法不能单独解决这个限制：

- 子目录分别放置 `Package.swift`：本地可用不等于标准远程 Git 依赖可直接寻址任意子目录。
- 为不同 product 增加不同名称：product 名不是独立 package 身份。
- 分别指定 Tag、branch 或 commit：没有为同一个 Git 包提供同时解析两个提交的能力。
- 在同一个根包中声明多个 `binaryTarget`：外层 package 的版本选择仍然只有一个。
- 修改 Git URL 的协议或拼写以制造不同身份：不能作为已验证、稳定的发布方案。

## 5. UniAppX 本地构建配置

### 5.1 已确认支持的入口

| 配置入口 | 管理方式 | 文档支持版本 |
| --- | --- | --- |
| `dependencies-pods` | CocoaPods | HBuilderX 3.8.5+ |
| `dependencies-spms` | SwiftPM | HBuilderX 5.0+ |
| `Frameworks/` | 直接集成 framework / XCFramework | 按 DCloud 原生插件规范配置 |

以下配置引用已推送的 `0.0.1` Tag，仍需在 UniAppX 消费项目中本地验证。

```json
{
  "deploymentTarget": "15.0",
  "dependencies-spms": [
    {
      "name": "PresetIOSPermission",
      "url": "https://github.com/head-js/preset-ios.git",
      "kind": "exactVersion",
      "version": "0.0.1"
    }
  ]
}
```

其中：

- `name` 对应根清单导出的 library product 名。
- `url` 指向 Git package 所在仓库。
- `version` 对该 Git package 施加版本要求，不是给 `name` 指定独立库版本。

### 5.2 同一仓库的多项依赖

`dependencies-spms` 支持按 product 配置多项依赖。同一个 Git 包使用 `exactVersion` 时，各项必须填写相同版本。当前只需配置 `PresetIOSPermission`。

本机 HBuilderX `5.34.2026102909` 的实现已读取核对：

- `spm.js` 的 `addSwiftPackagesToPbxproj` 遍历数组。
- `addSwiftPackageReference` 把 URL、版本要求写入 `XCRemoteSwiftPackageReference`，把 `name` 写入 `XCSwiftPackageProductDependency.productName`。
- 随后执行 `xcodebuild -resolvePackageDependencies`；没有替每个 product 独立处理同仓库不同版本的机制。
- SwiftPM 解析器源码要求同包多个 product 的最终绑定版本一致。

本机临时 Git 测试包的 SwiftPM 解析结果为：两个 product 均指定 `0.0.2` 时解析成功，同时指定 `0.0.2` 和 `0.0.1` 时发生冲突。此测试未运行 UniAppX。

### 5.3 “优先推荐 CocoaPods”的范围

已找到 DCloud 官方“推荐优先使用本地 Pod”的明确原文，针对 HBuilderX 5.13+ 的 **uni-app iOS 离线 SDK 集成**，比较对象是手工添加库文件。不能据此推导所有 UniAppX 第三方库均应优先采用 CocoaPods。

核对的 UniAppX UTS 依赖文档同时提供 CocoaPods 和 SPM 接入说明，未定位到对所有场景统一要求 CocoaPods 优先于 SPM 的表述。平台支持某种接入方式，也不代表一个仅声明 SPM 依赖的库会自动被转换成 Pod 的传递依赖。

## 6. PresetApp 如何使用已发布的 Permission

### 6.1 发布清单与 App 清单

本地及 `origin` 的 `0.0.1` Tag 均指向 [`691f8bf11cadd00c8e728001151cfe9f91bf1534`](https://github.com/head-js/preset-ios/commit/691f8bf11cadd00c8e728001151cfe9f91bf1534)。App 接入改动在后续提交 `5c4ab1a` 中。复现接入时使用包含该改动的 App 工程，由 SwiftPM 检出库的 `0.0.1`。

```text
PresetApp
├── PresetAppDependencies（本地 PresetApp/Dependencies）
│   └── PresetIOSPermission（GitHub head-js/preset-ios，0.0.1）
│       └── LocationPermission（GitHub sparrowcode/PermissionsKit，12.0.0）
└── PresetDeviceInfo（本地 PresetDeviceInfo）
```

| 文件 | 职责 |
| --- | --- |
| [根目录 Package.swift](../Package.swift) | 发布端清单。SwiftPM 读取所选 Tag 中的清单，获得 `PresetIOS` 导出的 `PresetIOSPermission`、源码路径及第三方依赖。 |
| [PresetApp/Dependencies/Package.swift](../PresetApp/Dependencies/Package.swift) | App 端清单。声明 GitHub 地址、精确版本和 `PresetIOSPermission` 产品。只升级 App 使用的库版本时，在这里改 `exact`。 |
| [Permission.swift](../PresetApp/Dependencies/Sources/PresetAppDependencies/Permission.swift) | 本地模块通过公开类型别名向[权限页面](../PresetApp/PermissionPage/PermissionPage+Actions.swift)提供 `PermissionController`、`PermissionCall` 和 `PermissionFailure`。 |
| [PresetDeviceInfo/Package.swift](../PresetDeviceInfo/Package.swift) | DeviceInfo 继续由 App 直接引用，独立于 Permission 的版本选择。 |

修改工作区里的 `PresetIOSPermission/` 不会改变当前 App 编译的权限库。升级流程见 [DEVELOPMENT.md](../DEVELOPMENT.md#更新-presetapp-使用的-permission)。

### 6.2 Xcode 工程和锁文件

日常只打开 [PresetApp.xcworkspace](../PresetApp.xcworkspace)。直接打开仓库根目录会进入发布包 `PresetIOS`。

- [project.pbxproj](../PresetApp.xcodeproj/project.pbxproj) 通过 `XCLocalSwiftPackageReference` 定位 `PresetApp/Dependencies`，再把 `PresetAppDependencies` 产品关联到 App target 并链接。工程中没有 Permission 的远程 URL、版本要求或对本地根包 `.` 的引用。
- [工作空间文件](../PresetApp.xcworkspace/contents.xcworkspacedata) 保留工程和 DeviceInfo 的入口。已删除重复的 `PresetApp/Dependencies` 条目。副本实验中，若只保留工作空间条目并删除工程中的产品引用与链接，SwiftPM 仍能解析远程包，但 App 编译时找不到 `PresetAppDependencies` 模块。
- [工作空间的 Package.resolved](../PresetApp.xcworkspace/xcshareddata/swiftpm/Package.resolved) 记录 SwiftPM 解析的远程版本和提交。由 Xcode 生成，随 App 清单一起提交。不要手改锁文件选版。

### 6.3 原生验证记录

2026-12-29 使用 Xcode 27.2 验证。各阶段的构建条件如下。

| 阶段 | 验证结果 |
| --- | --- |
| GitHub 直接接入实验 | 临时 App 副本不含根清单和本地 Permission 源码。禁用仓库缓存后，从 GitHub 下载两个远程包，核对 Tag 提交，Debug 模拟器构建成功。另一个保留本地源码的副本通过 Release 真机架构无签名构建，编译路径指向远程 checkout。 |
| App 独立清单 | 在没有锁文件和本地 Permission 源码的副本中，SwiftPM 使用可用缓存解析，生成的锁文件与工作空间一致，iPhone 12 模拟器构建成功。 |
| iPhone 16e | 独立清单方案通过 Debug 开发签名、覆盖安装和启动验证。设备回读 `0.0.1 (1)`，启动后进程仍在运行。产物包含 `PermissionsKit_PermissionsKit.bundle`，最低部署版本为 iOS 15.0。 |
| 清理重复工作空间条目后 | 使用新 DerivedData 和现有锁文件重新构建 iPhone 12 模拟器版本，确认 `PermissionController.swift` 来自 `SourcePackages/checkouts/preset-ios/`。清理后未重复真机安装。 |

本轮未验证权限弹窗和授权交互，也未在 iOS 15.0 上实际运行。UniAppX 验收进度见第 9 节。

### 6.4 依赖与功能边界

PermissionsKit 12 的发布说明明确移除了 CocoaPods 支持，只支持 SPM 安装。因此，仅给本库新增 podspec 不能自动完成现有传递依赖的转换。

库的功能边界不因发布方式改变：Permission 仍是 Swift 原生权限基础库，不持有业务或业务 UI，不把定位读取等业务加入权限包；不引入 Objective-C、Kotlin 或 React Native 方案。

## 7. 当前方案与历史选型记录

### 7.1 当前采用 GitHub + 标准 Git SwiftPM

- 满足源码托管 GitHub、使用方直接通过 Git URL 消费。
- 自然表达当前 PermissionsKit 的依赖链，也有 UniAppX 官方配置入口。
- 同一个 Git 包中的 product 共用解析版本，符合当前决策。

以下各节保留历史选型依据，不作为本次实施或验收要求。

### 7.2 单源码仓库 + 独立 Swift Registry 包身份

- 协议模型允许每个库具有独立的 `scope.package-name` 和数字版本；可以从同一源码仓库分别构造各库的源码归档。
- Cloudsmith 等服务支持 Swift Registry 发布；这不意味着必须自建服务器。
- Tuist Registry 主要提供现有开源包镜像，不能直接据此认定它支持任意 monorepo 子目录的独立发布。
- Registry 服务是否接受所需发布形式、成本与权限，以及 UniAppX 本地构建如何携带 Registry 配置，均未完成验证。
- Registry 下载服务与“直接从 GitHub 地址引入”的期望存在差别，不能未经说明就当成同一消费体验。
- 结论：保留调查，未定案，不能声称已满足全部要求。

### 7.3 GitHub Releases + XCFramework

- 可以在同仓库中分别构建和保存各库的版本产物，不必经过 CocoaPods。
- UniAppX 支持直接集成 XCFramework，但手工下载、复制产物不能自动满足包管理消费要求。
- 若外层仍是同一个 Git Swift Package 的多个 binary product，仍有共用版本限制。
- 若引入独立下载清单或适配层，需要明确其包身份、版本解析、依赖、校验、更新与 UniAppX 接入方式，不能只给出文件下载链接。
- 还需验证 PermissionsKit 的链接、资源、Swift 模块接口及跨工具链兼容，不得假设把依赖文件合在一起就可发布。
- 结论：交付格式候选，不是已经完整成立的发布与消费方案，不是本任务前提。

### 7.4 Carthage

- 支持 GitHub / Git 源码和远程二进制清单，强调去中心化。
- Git 模式仍按仓库选择版本，不自动解决同包独立选版。
- 不同二进制清单可以分别列出库的版本和下载地址，但需要进一步评估完整依赖交付。
- 调查时最新正式发布为 `0.40.0`，发布于 2024-09-09；需考虑维护和新工具链兼容，不能凭功能存在就立即推荐。
- 未找到 UniAppX 直接配置 Cartfile 的官方入口，若作为预处理工具仍需额外流程。
- 结论：对照候选，未证明满足本次完整需求。

### 7.5 CocoaPods

- 可以分发 Swift 源码，也可以分发二进制；不要求使用 Objective-C。
- Git 直接引用或自有 Specs 索引不要求向公共中心发布，可以表达同仓库多个独立 pod 及版本。
- 但官方在 2024 年明确进入维护模式，不再积极开发新功能；当前 Trunk 已只读，后续公告明确建议转向 SwiftPM。
- Git 引用、自有索引仍能工作，不足以支持把它选为本次新基础库的长期主发布路线。
- 结论：撤回此前优先推荐，不作为本次首选。不能为了绕开 SwiftPM 独立选版限制而忽略维护趋势。

### 7.6 拆分发布仓库、直接源码集成

- 为每个库提供独立 Git 仓库身份可以适配普通 Git SwiftPM 的独立选版，但不符合当前单一开发与发布仓库的前提；不能擅自引入镜像发布仓库。
- 下载源码、submodule、复制源码等方式不能自动提供目标包管理体验。一个 submodule checkout 本身也只有一个仓库提交，不能声称它解决了同仓库各子库独立选版。
- 结论：不作为默认替代答案；如需改变仓库边界或消费方式，必须明确说明改变了哪项要求。

## 8. 讨论中已经纠正的结论

1. `permission-0.0.1` 前缀不是 iOS 必须遵守的版本规范。
2. “单仓库多个 product”不等于“多个可独立选版的包”。
3. 用户保持旧仓库版本，不代表可以在同一 App 中同时选择各库的不同版本。
4. `dependencies-spms` 是数组，不代表同一个 Git package 可以同时解析两个不同的精确版本。
5. XCFramework、SPM、GitHub 不是同层互斥选项；应比较完整组合方案。
6. CocoaPods 仍可使用、自有源不受 Trunk 发布关闭影响，不等于适合新库长期选型。
7. 平台同时支持 CocoaPods 和 SPM，不等于会自动转换二者的传递依赖。
8. 本地 package 可编译、GitHub 保存源码、远程包可解析、UniAppX 可构建，是不同证据，不能合并宣称已完成。

## 9. 共享版本方案的验收标准

- [x] 核对远程 `0.0.1` Tag、提交 SHA、根清单导出的 `PresetIOSPermission` 及源码路径，见第 6 节。
- [x] 在隔离的原生 App 副本中禁用仓库缓存，通过 GitHub URL 和精确版本 `0.0.1` 引入 Permission，核对解析提交与 Tag 一致，排除本地路径替换。
- [x] 验证 `PermissionsKit 12.0.0`、`LocationPermission` 和所需资源随依赖链交付，无需使用方手工补齐。
- [x] 验证 PresetApp 使用独立清单引入远程 Permission，保留 DeviceInfo 本地引用，最低部署目标为 iOS 15.0。构建与真机验证范围见第 6.3 节。
- [ ] 使用 UniAppX 的 `dependencies-spms` 在本机完成解析和编译，记录实际结果。

## 10. 资料与本机实现

以下资料核对日期为 2026-12-29；动态文档、服务能力和维护状态后续实施前应复核。

- [JitPack：发布与消费流程](https://docs.jitpack.io/readme/)
- [JitPack：多模块构建](https://docs.jitpack.io/building/#multi-module-projects)
- [SwiftPM：添加依赖](https://docs.swift.org/main/documentation/packagemanagerdocs/addingdependencies/)
- [SwiftPM：依赖解析失败与约束冲突](https://docs.swift.org/main/documentation/packagemanagerdocs/resolvingdependencyfailures/)
- [SwiftPM 解析器源码：同包 product 的最终版本绑定](https://github.com/swiftlang/swift-package-manager/blob/main/Sources/PackageGraph/Resolution/PubGrub/PubGrubDependencyResolver.swift)
- [Swift Registry 协议](https://docs.swift.org/main/documentation/packagemanagerdocs/registryserverspecification/)
- [SwiftPM：使用 Registry](https://docs.swift.org/main/documentation/packagemanagerdocs/usingswiftpackageregistry/)
- [DCloud：UTS 使用 SwiftPM](https://doc.dcloud.net.cn/uni-app-x/plugin/uts-ios-spms.html)
- [DCloud：UTS 使用 CocoaPods](https://doc.dcloud.net.cn/uni-app-x/plugin/uts-ios-cocoapods.html)
- [DCloud：原生插件结构与 Frameworks](https://doc.dcloud.net.cn/uni-app-x/plugin/uts-plugin.html#frameworks)
- [DCloud：uni-app 离线 SDK 本地 Pod 推荐的适用范围](https://nativesupport.dcloud.net.cn/AppDocs/usemodule/iOSModuleConfig/common)
- [PermissionsKit 12.0.0 发布说明](https://github.com/sparrowcode/PermissionsKit/releases/tag/12.0.0)
- [PermissionsKit 12.0.0 清单](https://github.com/sparrowcode/PermissionsKit/blob/12.0.0/Package.swift)
- [CocoaPods 维护计划](https://blog.cocoapods.org/CocoaPods-Support-Plans/)
- [CocoaPods Trunk 只读计划](https://blog.cocoapods.org/CocoaPods-Specs-Repo/)
- [CocoaPods 后续公告：The future of Xcodeproj](https://blog.cocoapods.org/)
- [CocoaPods Podfile 与 Git 来源](https://guides.cocoapods.org/syntax/podfile.html)
- [CocoaPods Podspec：源码、版本与二进制](https://guides.cocoapods.org/syntax/podspec.html)
- [Carthage：Git 与二进制清单](https://github.com/Carthage/Carthage/blob/master/Documentation/Artifacts.md)
- [Carthage 0.40.0 发布记录](https://github.com/Carthage/Carthage/releases/tag/0.40.0)
- [GitHub Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)
- [Cloudsmith Swift Registry](https://docs.cloudsmith.com/formats/swift-registry)
- [Tuist Registry 开放公告](https://tuist.dev/blog/2025/11/26/opening-registry)
- [Swift Package Index：Index、Registry 与 SwiftPM 的区别](https://swiftpackageindex.com/blog/what-is-a-package-registry)

本机 HBuilderX 已读取的实现位置（仅作为本机版本证据）：

- `/Applications/HBuilderX.app/Contents/HBuilderX/plugins/uts-development-ios/dependences/buildFramework/spm.js`：SPM 配置、工程引用生成、版本解析及 Pods 冲突检查。
- `/Applications/HBuilderX.app/Contents/HBuilderX/plugins/uts-development-ios/dependences/buildFramework/cocoapods.js`：Podfile 生成及 `pod install`。

动态分支源码链接用于说明本次核对依据，不应代替未来实施时对所用工具链固定版本的验证。
