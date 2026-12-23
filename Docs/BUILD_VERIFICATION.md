# 1.0.0 / 11 构建验收

2026-11-12，隔离使用独立iOS26 SDK编译、链接并打包，没有修改原始SDK或全局xcode-select。

## 实际工具

- 默认安装：Xcode16.2、Swift6.0.3、iPhoneOS18.2 SDK。
- 本次：项目build/XcodeHost.app内隔离宿主；build/toolchains/swift-6.2.xctoolchain/usr/bin/swiftc（Swift6.2）与clang17。
- 链接驱动：隔离宿主默认clang16，ld1115.7.3。
- SDK：用户提供的独立iPhoneOS26.0.sdk，通过当前进程DEVELOPER_DIR和-sdk iphoneos26.0接入；实际编译/链接的SDK参数指向SDK26。用户机器路径不写入公开文档。
- Swift6.0.3无法解析SDK26部分~Copyable/~Escapable/@lifetime接口，因此使用独立Swift6.2。未关闭Swift模块或编辑SDK头文件。

## 产物与二进制

`build/WCMigrate-1.0.0-sdk26-adhoc.ipa`

SHA-256：`6e45985ec6aaf98dd278befd4ba978c400c82908dfc3aeb8424463622554b4d7`

主Mach-O：arm64、LC_BUILD_VERSION平台IOS、SDK26.0、最低17.0。Info.plist版本1.0.0/build11、DTSDKName iphoneos26.0、MinimumOSVersion17.0，与二进制一致。Bundle ID local.xchat.transfer，App Group group.local.xchat.transfer。没有App扩展，因此没有额外扩展Mach-O验收项。

ZIP完整性、独立解包后的codesign --verify --deep --strict、entitlements核对通过。adhoc签名，没有embedded.mobileprovision，需要适合设备的重签安装环境。真实设备安装、运行、微信兼容性和手机性能均未验证。

## 复现与证据

```sh
SDK26='/absolute/path/iPhoneOS26.0.sdk' XCODE_SOURCE='/Applications/Xcode.app' ./Scripts/build-sdk26.sh
python3 Scripts/verify-ipa.py build/WCMigrate-1.0.0-sdk26-adhoc.ipa
./Scripts/package-source.sh
```

本机完整日志保存在项目build内（不加入Git）：v100-sdk26-source-label-final.log、sdk26-final.log、sdk26-macho.txt、sdk26-signature.log、sdk26-zip-validation.log、v100-final-verification.json。源码包不包含日志、研究克隆、Apple SDK、工具链或个人路径。

72项核心测试（大文件可选项另见测试说明）、ZIP host测试通过；1.0设置界面明/暗模式定向回归通过；前版完整UI回归详见TEST_MATRIX.md。

最终源包在独立导出目录重新运行核心测试：72项、1项可选大文件跳过、0失败。最后一次SDK26目标平台识别失败日志sdk26-build-20261112-183213.log保留，结束模拟器构建后重试成功；未更改全局SDK或平台。


## 应用列表未知布局修订（1.0.2 Build 27）

用户 iOS 26.4.2 日志中，数据库 15.8 MB，固定布局候选 26.5 仅映射 476/2056 条路径，触发低于半数时拒绝整批解析的条件；26.5 是解析候选标签，不是检测到的系统版本。完整 inode 扫描预估约 25–28 小时，不作为实用修复。

对照 WQFiles 提交 0d9c28c7e283e729b7cef4e18adcce145920dbdb、WQManager 提交 112586b81563ce8bdb844fd9480e0d3e004821d7 和 GestaltX 提交 d1d5473734440e8f2e797494ac373427c02fd674。采用新版 WQFiles 的未知布局路径发现、按系统 build 缓存、稳定读取和解析工作量限制。推断结果不作为容器 Bundle ID，仍由现有 WQAccess 标识符读取链核验；身份无法核验则不展示为可用应用。未导入 GestaltX 源码。

Scripts/test-launchservices.sh 启用 WQ_LS_TESTING，全部解析回归通过（含本地部分布局匹配回退测试）；Swift 核心测试 125 项、跳过 1 项、失败 0 项。首次本地测试发现默认 macOS SDK 缺少 CoreGraphics，脚本改用完整的 CommandLineTools macOS SDK；上游 WQVerbatim API 与现有本地化不匹配，名称返回适配为现有接口。

构建命令：

```sh
SDK26='/absolute/path/iPhoneOS26.0.sdk' IPA_OUTPUT="$PWD/build/WCMigrate-1.0.2-app-list-fix.ipa" Scripts/build-sdk26.sh
```

Mach-O：arm64、iOS 真机平台 2、SDK26.0、最低系统17.0；无扩展；ZIP 完整性及 adhoc 签名验证通过。未包含 provisioning profile，需要重新签名安装；未进行用户设备上的安装和运行验证。合成数据库测试不等于用户原始数据库验证。

IPA SHA256：01659894d46364dc9a7d4e33b141143580b838a245533ee03c18201615ca8ce6。


## 仅显示五个应用的后续修订

更新后的 iOS 26.4.2 设备日志确认，未知布局备用解析已经发现 466 个 Application 数据容器和 1517 个扩展容器，但 Swift 应用分类要求存在 .app 安装路径；未知布局刻意不提供猜测的安装路径，造成微信等第三方应用被拒绝。此前数据库解析修订未覆盖这个筛选环节。

本次保留安装包身份冲突、隐藏标签、扩展与服务的显式排除。安装路径缺失时，允许通过 WQAccess 确认标识并取得授权的顶层 Application/UUID 数据容器作为第三方应用候选；不接受 PluginKitPlugin、InternalDaemon、嵌套目录或身份不匹配。Apple 系统容器缺少安装信息时仅保留明确列出的常用用户应用。第三方 Application 类容器仍可能包含未标记的辅助应用，这种备用分类不等于安装包 APPL 元数据验证。身份来源不使用未知布局推断的 Bundle ID。

将分类缓存升级为 v2，保存已确认的容器标识；旧 v1 缓存触发重新发现，避免重启后再次过滤无安装路径的应用。新增发现汇总日志，分别记录候选数、身份授权确认数和缺少安装路径数。补充无安装路径的微信/多开、系统组件排除、身份不匹配、扩展路径、缓存兼容回归测试。Swift 测试共129项，跳过1项，失败0项。用户设备的最终应用数量仍待重新安装验证。


## 2026-11-15：持久工具与构建缓存分离

- 复用的隔离 Xcode 宿主现在位于 `.tooling/XcodeHost.app`。
- Swift 6.2 / Clang 17 位于 `.tooling/toolchains/swift-6.2.xctoolchain`。
- 原有本地宿主、已解出的工具链通过移动复用，没有重新下载；独立 iPhoneOS26.0.sdk 仍使用原路径的符号链接。
- `prepare-sdk26.sh` 优先复用宿主已有的 SDK 链接。安装完成且编译器可运行后，删除下载的 Swift pkg 和临时解包副本。
- `build-sdk26.sh` 使用上述持久路径，继续复用唯一的 `build/sdk26-device` 真机构建目录。源码变化时仍需正常增量编译。
- 在项目根目录执行 `./Scripts/build-sdk26.sh` 即可使用已准备好的本地环境；首次准备新环境时仍需设置 `SDK26`，必要时设置 `XCODE_SOURCE`。
- 执行 `./Scripts/clean-build-cache.sh` 清理旧 DerivedData、旧模拟器产物、xcresult 和 Swift Package 构建缓存。保留 `.tooling`、当前真机构建目录、IPA、日志、截图和诊断证据。执行前应结束本项目正在运行的构建或测试。
- 不要删除 `.tooling`，否则后续需要重新准备构建宿主和工具链。脚本不会修改全局 xcode-select 或系统安装的 SDK。

本次验证：shell 语法检查通过；准备脚本连续运行两次，无下载；迁移后的宿主 `xcodebuild -showBuildSettings` 确认为 iphoneos26.0、最低 iOS 17.0、Bundle ID `local.xchat.transfer`。本次未重新编译或发布 IPA。


## 2026-11-15 · Native Xcode 27.2 / SDK 27.2 trial

- Built successfully using `/Applications/Xcode.app/Contents/Developer`, Xcode 27.2 (27B52), Apple Swift 6.4.2 and Apple clang 21.0.0. No standalone toolchain or SDK26 host was used.
- SDK: `/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS27.2.sdk`.
- Compiler/linker directory: `/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin` (`swiftc`, `clang`, `ld`). Compile and link commands in `build/sdk27.2/first-build.log` select this SDK.
- Reproduce: `./Scripts/build-sdk27.sh`. Only this process uses `DEVELOPER_DIR`; global xcode-select remains unchanged.
- Output: `build/WCMigrate-1.0.3-sdk27.2-adhoc.ipa` (1,984,203 bytes).
- SHA-256: `fea9de6367894896bd762a49a087b539968adef4362c28e015dc09609c2f00c6`.
- Actual Mach-O LC_BUILD_VERSION: platform IOS, SDK 27.2, minimum 17.0, arm64, linker 27106.1. Info.plist matches; version 1.0.3 / build 27; bundle ID and application-group entitlement unchanged. No app extensions.
- IPA ZIP integrity and ad-hoc codesign verification passed. No provisioning profile; ordinary installation requires re-signing. Device installation, launch, UI appearance and migration runtime have not been tested.
- First complete build: `build/sdk27.2/first-build.log`; final reproducible build: `build/sdk27.2/final-build.log`; verification: `build/sdk27.2/ipa-verification.json`.
- Nonblocking diagnostics include existing Swift weak-capture warnings, MD5 deprecation (account directory matching), an unrelated malformed user toolchain entry, and skipped AppIntents metadata extraction. No source changes were needed for SDK27.2 compilation.
- Added `Scripts/build-sdk27.sh`; `Scripts/verify-ipa.py` accepts an optional expected SDK version, retaining 26.0 as its default.


## 1.0.4（Build 29）· 重装后配置恢复修复

- 修复场景：微信备份配置后卸载并重装，系统为新安装分配了不同的数据容器 UUID；旧逻辑继续使用缓存的旧容器路径，导致迁移/合并恢复报错。现在启动、迁移预览/确认及配置还原前重新发现应用，按稳定的 Bundle ID 绑定当前数据容器。
- 预览与安全边界：目标容器路径变化会清除路径相关预览，要求重新检查；中断任务续传仍要求原任务目录完全匹配，不自动切换容器。
- 回归验证：`ApplicationListingTests` 11 项和 `ConfigurationTests` 14 项通过（25 项，0 失败）。新增测试删除旧微信容器、创建同一应用身份的新容器，再验证合并还原写入新容器且保留目标独有文件。该测试验证应用逻辑，不替代真机微信兼容性测试。
- 构建：Xcode 27.2（27B52）、Apple Swift 6.4.2、iOS SDK 27.2；arm64、iOS 最低版本 17.0、Bundle ID `local.xchat.transfer`。
- IPA：`Releases/WCMigrate-1.0.4-build29-reinstall-container-fix-sdk27.2-adhoc.ipa`（1,992,704 bytes）。SHA-256：`41a8432134e64d2b57826022d7396897e26a69bec74128156fb8656ec1362dc3`。ZIP 完整性及 ad-hoc 签名检查通过；未包含 provisioning profile，真机安装、运行及微信数据兼容性尚未验证。
- 重建：`./Scripts/build-sdk27.sh`；验证：`python3 Scripts/verify-ipa.py Releases/WCMigrate-1.0.4-build29-reinstall-container-fix-sdk27.2-adhoc.ipa 27.2`；源码包：`./Scripts/package-source.sh`。


## 1.0.5（Build 32）· 2026-12-21

- 变更：大目录的替换/直接移动和暂存不再被 50,000 项清单上限拦截；合并仍保留清单上限。每次打开暂存应用选择器重新扫描，迁回前按已核验的应用身份再次绑定当前容器。
- 定向回归：`ApplicationListingTests.testRefreshRebindsSelectionWhenReinstallChangesContainerUUID` 和 `DataStagingTests.testStagingMovesDirectoryWithMoreThanFiftyThousandEntries` 通过，2 项、0 失败。后者实际创建 50,001 个额外文件，确认目录移动成功且内容数量正确。日志：`build/release-1.0.5-regression.log`。
- 测试范围：本次运行上述两项定向回归，未重跑完整套件；此前完整 `DataStagingTests` 运行曾有 4 项 `invalidPath` 失败，尚未解决，不能将本次结果视为完整套件通过。
- 构建：Xcode 27.3（27C47）、iOS SDK 27.3，Release、arm64、最低 iOS 17.0；`CFBundleShortVersionString=1.0.5`、`CFBundleVersion=32`。`./Scripts/build-sdk27.sh` 现在默认读取当前 Xcode 的 iOS SDK，可用 `SDK_VERSION` 指定已安装版本。
- IPA：`build/WCMigrate-1.0.5-sdk27.3-adhoc.ipa`，2,001,276 bytes；SHA-256：`6c963078df7937c77734159ad4e430bafff4c236bfb1fb520432e4b2c7db4fa0`。ZIP 完整性、Mach-O/Info.plist 一致性、ad-hoc 签名与 entitlement 检查通过。日志：`build/sdk27.3/final-build.log`；验包报告：`build/sdk27.3/ipa-verification.json`。
- 复现：`./Scripts/build-sdk27.sh`；`python3 Scripts/verify-ipa.py build/WCMigrate-1.0.5-sdk27.3-adhoc.ipa 27.3`；`./Scripts/package-source.sh`。
- 未包含 provisioning profile，普通真机安装需重新签名；尚未完成真机安装、启动、微信数据迁回和 iOS 27.3 运行验证。

## 1.0.5（Build 34）· 2026-12-22

- 已复跑 `swift test -c release`：共 141 项，140 项通过，1 项可选大文件基准测试跳过，0 失败。`DataStagingTests` 24 项全部通过，包括 Build 32 验收记录中的 4 项 `invalidPath` 失败用例。
- 暂存回归用例额外创建 50,001 个文件，验证按路径暂存、迁回和目标原内容保留。此测试不是百万文件真机测速，也不验证微信内部数据库兼容性。
- iOS 27.2 模拟器：迁移取消后重新确认、移动和复制暂存弹窗取消、新手导览三项定向测试通过。导览测试修正了旧设置标签定位方式后复跑通过。
- 未进行真机安装、运行和真实微信数据迁回验证。

## 1.0.5（Build 35）· 2026-12-23

- 回归复现：macOS 测试中将目标文件设为 immutable。旧实现对 `rename(destination, backup)` 返回 EPERM 并中断；新实现用只读 descriptor 校验 inode/device/大小及 SHA-256。
- 两项受保护文件回归通过：相同内容的目标副本保留原 inode 并继续后续映射；不同内容保留来源和目标原件、失败收据含具体路径，解除保护后可续传成功。测试还验证 `/var` 与 `/private/var` 路径别名续传，并拒绝越出目标容器的旧 pending 记录。
- 完整 Swift 测试：143 项，142 项通过，1 项显式大文件基准跳过，0 失败。
- IPA：Xcode 27.3（27C47）、iOS SDK 27.3，arm64、最低 iOS 17.0。IPA 的 adhoc 签名和 ZIP 检查通过；未真机安装或运行。本构建不含 provisioning profile。
