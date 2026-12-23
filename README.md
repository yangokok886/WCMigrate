# WCMigrate

WCMigrate 是面向 iPhone 和 iPad 的原生应用数据迁移工具，主要用于微信及其多开应用。适配范围为 **iOS 26.0–27.3**，iOS 27.3 尚未完成真机验证。

**当前源码：1.0.5（Build 35）**。版本 `v1.0.5` 后续源码增量：

- 替换时目标文件拒绝重命名，仅在内容哈希完全相同时保留原件并继续；不同内容或无法读取时停止并保留来源与任务记录。
- 修复 `/private/var` 与 `/var` 容器路径别名导致中断任务无法续传。
- 暂存和迁移采用二次确认弹窗；移动暂存/迁回不再逐个扫描百万级文件。



- **弹窗确认**：选好应用和路径后，点暂存、迁回、继续任务或开始迁移，在弹窗中核对操作。无需先打开确认开关，点“取消”不会执行操作。操作前仍需退出相关应用。
- **整目录暂存与迁回**：新建的同卷移动暂存和迁回任务按所选路径显示进度，操作前后核对路径身份，不逐个统计或校验子文件。开启“保留原应用数据”会改为复制暂存，仍需逐项检查。普通迁移和合并不使用这项优化。

[TG频道](https://t.me/xxuegao6) · [GitHub](https://github.com/yangokok886/WCMigrate) · [GPL-3.0-or-later](LICENSE)

## 功能

![WCMigrate 1.0.2 功能介绍](Marketing/WCMigrate-1.0.2-features-wechat.jpg)

- **产品导览**：在真实页面高亮要点击的位置，使用示例数据演练；支持下一步、跳过及设置中重新查看，不操作真实数据。
- **数据暂存**：独立底部页面，支持选择任意沙盒文件或文件夹、保留来源、中断后续传、恢复与删除记录；只有一个微信时，可先暂存再重装、迁回。不要在暂存期间卸载 WCMigrate。详见 [引导与暂存说明](Docs/ONBOARDING_AND_DATA_STAGING.md)。
- **微信账号识别**：浏览账号目录及查看暂存记录时，优先显示微信号，获取不到则显示 wxid；根据 Documents/LoginInfo2.dat 的身份字段及 wxid 的 MD5 对应目录，解析不到不猜测。
- **首次使用免责声明**：阅读到底部并同意后进入，自动准备“插件配置备份”和“数据暂存”目录。

- 选择两个应用，以及沙盒内任意文件或文件夹；默认对应相对路径，也可自定义目标位置。
- **替换**：应用1覆盖到应用2，所选目标目录内多余内容删除；“保留原文件”默认关闭，关闭时直接移动；开启后复制并保留来源，但速度会变慢。
- **转换**：两边所选路径互换；目标不存在时移动到目标。使用同文件系统原子交换或排他移动。
- **合并**：应用1覆盖到应用2，同名直接替换，应用2独有内容保留；可选保留来源，关闭后直接移动。
- 插件配置独立手动备份，默认选择 `Library/Preferences`，支持递归“仅备份 plist 文件”。不会自动备份几十GB聊天数据，配置备份也不是迁移前置条件。
- 配置支持ZIP分享、plist/ZIP导入，以及对指定应用执行配置替换或合并。备份关联应用身份而非旧数据容器 UUID；微信重装后重新检测应用，可将原备份合并到新容器。
- 操作期间屏幕常亮，显示进度、估算剩余时间和“请勿离开当前页面”。
- 新任务持久化检查点；中断后可在迁移记录或未完成配置备份中检查并继续。长诊断支持分页阅读、全文复制与分享。

复制优先使用APFS写时复制，不支持时回退流复制，并保留完整哈希校验。应用图标优先读取本地，必要时可通过Apple公开商店接口查询Bundle ID；可关闭商店回退。

## 使用边界

操作前退出被操作的应用，WCMigrate 保持前台。暂存到 WCMigrate 独立文件夹时，只需退出外部应用；不会替换 WCMigrate 活动数据。替换会删除所选目标范围内的多余文件，转换会改变两边内容；没有整任务回滚。配置恢复会重新发现系统应用，并按应用 Bundle ID 定位当前数据容器；普通迁移的中断续传仍校验原任务路径，不会把部分完成的任务重定向到重装后的容器。恢复会校验来源、目标和已完成结果，发现外部变更或未知状态会停止。未完成单文件重新传输，不是字节偏移续传，也不保证任意掉电或存储故障均能恢复。旧版任务没有完整恢复计划。

文件合并不是SQLite聊天记录行级合并；文件校验通过不代表微信账号、密钥、数据库版本与媒体索引兼容。Keychain与登录态不迁移。系统权限和签名影响容器与图标读取，不能保证每个应用均可访问。支持系统范围不等于每个小版本已完成真机验证。

## 构建

SwiftUI + Objective-C + C，入口 `XChatTransfer.xcodeproj`；`project.yml` 可由XcodeGen重建。单主应用target，无分享扩展，无外部Swift Package/CocoaPods依赖。保留最低部署iOS17、Bundle ID `local.xchat.transfer` 与App Group `group.local.xchat.transfer`；容器访问功能要求iOS26及以上。

使用含iOS26 SDK、兼容Swift编译器的Xcode，在工程中配置自己的签名团队和App Group后构建。无设备授权的adhoc校验签名不能直接普通安装。

```sh
xcodegen generate
xcodebuild -project XChatTransfer.xcodeproj -scheme XChatTransfer \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath build/device CODE_SIGNING_ALLOWED=NO build
./Scripts/test.sh
./Scripts/test-archive.sh
```

使用本机 Xcode 的 iOS SDK 构建（Build 35 使用 Xcode 27.3 / iOS SDK 27.3，无需切换全局 Xcode；设置自己的签名后可按需调整构建脚本）：

```sh
# 使用当前 Xcode 的 iOS SDK（Build 35 使用 27.3）；可用 SDK_VERSION 指定已安装版本。
./Scripts/build-sdk27.sh
python3 Scripts/verify-ipa.py build/WCMigrate-1.0.5-sdk27.3-adhoc.ipa 27.3
./Scripts/package-source.sh
```

独立SDK26与Xcode16.2宿主的隔离构建（需要macOS、XcodeGen、网络下载Swift6.2及足够磁盘空间）：

```sh
SDK26='/absolute/path/iPhoneOS26.0.sdk' \
XCODE_SOURCE='/Applications/Xcode.app' ./Scripts/build-sdk26.sh
python3 Scripts/verify-ipa.py build/WCMigrate-1.0.5-sdk26-adhoc.ipa
./Scripts/package-source.sh
```

脚本仅在项目build目录准备工具，不更改全局xcode-select或覆盖原始SDK。源码不包含Apple SDK、Xcode或Swift工具链。源码发布包由 `./Scripts/package-source.sh` 生成到 `build/WCMigrate-1.0.5-source.zip`。详见 [测试说明](Docs/TEST_MATRIX.md)、[构建验收](Docs/BUILD_VERIFICATION.md) 和 [1.0.5 更新记录](CHANGELOG.md)。

## 许可证与逐项致谢

本项目采用 **GPL-3.0-or-later**，见 [LICENSE](LICENSE)。第三方源码保留原始版权头和许可；分发修改后的二进制时须遵循GPL要求提供对应源码与构建脚本。

- 感谢 **Taj C (forcequit)** 的 [worse_query](https://github.com/forcequitOS/worse_query)：容器访问使用该漏洞利用技术，经下述容器访问源码接入。
- 感谢 **kolbicz** 的 [WQFiles](https://github.com/kolbicz/WQFiles)：实际包含容器授权、LaunchServices枚举、核心辅助、本地化与ZIP源码；图标路径查找和占位图判断改编自其实现。
- 感谢 **murk-sus** 的 [KAMUI](https://github.com/murk-sus/kamui-escape)：fsgetpath容器枚举思路经上述源码沿用。
- 感谢 **hseons** 的 [WQManager](https://github.com/hseons/WQManager)：参考本地图标优先、系统图标多格式及Apple商店回退策略，没有包含其源码文件或二进制。
- 感谢 [AppsManager27](https://git.jbjflab.top/admin/AppsManager27) 的维护者：早期可行性调研参考，没有包含其hook、原应用或IPA。
- 感谢上游本地化贡献者 [iosrxwy](https://github.com/iosrxwy)、[hfip](https://github.com/hfip)、[hooray804](https://github.com/hooray804)。

固定提交、具体文件和引用关系见 [第三方源码与致谢](Docs/THIRD_PARTY_NOTICES.md)。Apple系统框架、zlib、SQLite通过系统SDK链接，仓库不捆绑其源码。


### 配置文件名适配与证书到期提醒（build 12）

- 默认自动把来源应用包名对应的 plist 适配为目标应用包名，支持迁移、转换及配置还原；关闭后弹窗确认，文件任务继续运行。
- 设置可查看描述文件、签名证书名称与到期时间，开启到期提醒后选择提前3/7/15/30天，每天一次系统本地通知。
- [实现、使用边界和参考致谢](Docs/CONFIGURATION_RENAME_AND_CERTIFICATES.md)。

## 文件共享（1.0.1）

已开启原位打开和 Documents 文件共享。配置备份保存在「文件 → 我的 iPhone → WCMigrate → 插件配置备份」，更新时迁入原 Application Support 中的备份；冲突时保留旧备份并报告诊断。备份包含 manifest.json 与 payload，修改或删除内容会影响校验/还原；单独放入 plist/ZIP 后仍需在应用内导入。微信与插件实际配置仍位于目标应用的 Library/Preferences。迁移日志等内部状态继续存放 Application Support。

签名信息界面仅展示证书昵称和证书到期时间，日期固定为中文年月日时分，关闭提醒也可查看。提醒内部仍以证书和描述文件较早的截止时间安排，避免描述文件先过期时漏报。
