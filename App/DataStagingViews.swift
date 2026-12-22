import SwiftUI

struct DataStagingView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var tour: ProductTour
    @State private var create = false
    @State private var deleteRecord: StagedData?
    var body: some View {
        List {
            Section {
                Button { create = true; if tour.active { tour.advance(.stagingCreate) } } label: { Label("暂存一个应用的数据", systemImage: "tray.and.arrow.down").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(Rectangle()) }
                    .buttonStyle(PathActionStyle()).foregroundStyle(Color.xctAccent).disabled(store.busy).accessibilityIdentifier("createStaging").tourTarget("stagingCreate", action: { create = true; tour.advance(.stagingCreate) })
            } footer: {
                Text("没有第二个微信也能先搬出数据。可选择移动，或开启“保留原应用数据”进行复制。原应用退出，WCMigrate 保持前台。")
            }
            Section("暂存记录") {
                if store.stagedData.isEmpty { Text("尚无暂存数据").foregroundStyle(.secondary) }
                ForEach(store.stagedData) { item in
                    NavigationLink { StagedDataDetail(id: item.id) } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(item.application.displayName).font(.headline)
                            if let identifier = item.accountIdentifier, !identifier.isEmpty {
                                Text(identifier).font(.subheadline.monospaced()).foregroundStyle(Color.xctAccent)
                            }
                            Text(item.state.title).font(.subheadline).foregroundStyle(item.state == .stored ? Color.xctAccent : Color.secondary)
                            Text(item.created, style: .date).font(.caption).foregroundStyle(.secondary)
                        }.padding(.vertical, 5)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("删除", systemImage: "trash", role: .destructive) { deleteRecord = item }
                            .disabled(store.busy || store.scanning).accessibilityIdentifier("deleteStaging")
                    }
                }
            }
            Section {
                Label("暂存期间不要卸载 WCMigrate", systemImage: "exclamationmark.shield").foregroundStyle(.orange)
                Text("数据位于本软件 Documents/数据暂存，卸载本软件会一并删除。请在暂存完成并核对所需数据后再处理旧应用。暂存内容不包含所选路径之外的数据。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }.navigationTitle("数据暂存").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $create) { CreateStagingView() }
            .task { await store.refreshRecords() }
            .refreshable { await store.refreshRecords() }
            .alert("删除暂存记录？", isPresented: Binding(get: { deleteRecord != nil }, set: { if !$0 { deleteRecord = nil } })) {
                Button("删除暂存数据", role: .destructive) { if let item = deleteRecord { Task { await store.deleteStagedData(item) } }; deleteRecord = nil }
                Button("取消", role: .cancel) { deleteRecord = nil }
            } message: { Text("这会永久删除本记录的暂存文件和续传记录，不会自动迁回。若暂存时关闭了保留原数据，暂存区可能是唯一副本，请确认不再需要。") }
    }
}

struct CreateStagingView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var tour: ProductTour
    @State private var source: AppInstance?
    @State private var paths: Set<String> = ["Documents", "Library"]
    @State private var picker = false
    @State private var browse = false
    @State private var custom = false
    @State private var path = ""
    @State private var keepSource = false
    @State private var confirm = false
    var body: some View {
        ScrollViewReader { proxy in
        VStack(spacing: 0) {
        List {
            Section("来源应用") {
                Button { picker = true; if tour.active { tour.advance(.stagingSource) } } label: {
                    HStack {
                        ApplicationIcon(application: source, size: 40)
                        Text(source?.displayName ?? "选择掉签或需要暂存的应用").foregroundStyle(.primary)
                        Spacer(); Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }.frame(minHeight: 52).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("stagingSource").tourTarget("stagingSource", action: { picker = true; tour.advance(.stagingSource) })
            }
            Section {
                ForEach(paths.sorted(), id: \.self) { item in
                    HStack { Label(item, systemImage: "folder").font(.subheadline); Spacer(); Button { paths.remove(item) } label: { Image(systemName: "minus.circle").foregroundStyle(.red).frame(width: 44, height: 44) }.accessibilityLabel("移除 " + item) }
                }
                Button { browse = true } label: { Label("浏览并选择文件或文件夹", systemImage: "folder.badge.plus") }.disabled(source == nil)
                Button { custom = true } label: { Label("手动添加相对路径", systemImage: "plus.circle") }
            } header: { Text("暂存内容") } footer: {
                Text("默认选择 Documents 和 Library，包含其中的 Preferences。可以浏览沙盒改选任意文件或文件夹，也可手动填写相对路径；不要重复选择父目录及其子目录。路径不存在或访问被拒绝时会停止并显示诊断。")
            }
            Section("暂存方式") {
                Toggle("保留原应用数据", isOn: $keepSource)
                Text(keepSource ? "复制到暂存区，原应用里的所选文件保留不动。" : "整目录快速移动，只核对所选路径，不逐个检查子文件。成功后所选内容从原应用移走。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("目标") {
                Label("WCMigrate · 独立数据暂存区", systemImage: "tray.full")
                Text("不会替换本软件自己的 Documents、Library 或插件配置备份。以独立记录保留目录结构，供重装后迁回。").font(.footnote).foregroundStyle(.secondary)
            }
        }.navigationTitle("暂存数据").navigationBarTitleDisplayMode(.inline).navigationBarBackButtonHidden(tour.active)
            .disabled(store.busy)
        BottomAction {
                    Button("检查并暂存") { if tour.active { tour.advance(.stagingStart) } else { confirm = true } }.buttonStyle(PrimaryButton()).tourTarget("stagingStart")
                        .disabled(source == nil || paths.isEmpty || store.busy || store.scanning)
        }
        }
            .productTourOverlay()
            .sheet(isPresented: $browse) {
                if let source { NavigationStack { DirectoryBrowser(instance: source, relative: nil, mode: .source, selectionOverride: $paths) } }
            }
            .sheet(isPresented: $picker) {
                if tour.active { TourApplicationPicker(choice: .stagingChoice) { source = $0; picker = false } }
                else { StagingApplicationPicker { source = $0; picker = false } }
            }
            .alert("添加相对路径", isPresented: $custom) {
                TextField("例如 Library/Preferences", text: $path).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button("添加") { if !path.isEmpty { paths.insert(path); path = "" } }; Button("取消", role: .cancel) {}
            } message: { Text("相对于来源应用的沙盒根目录。文件和文件夹均可选择。") }
            .alert(keepSource ? "复制所选数据到暂存区？" : "把所选数据移入暂存区？", isPresented: $confirm) {
                Button(keepSource ? "开始复制" : "开始移动", role: .destructive) { if !tour.active, let source { store.stageData(from: source, paths: paths, keepSource: keepSource) } }
                Button("取消", role: .cancel) {}
            } message: {
                let action = keepSource ? "将复制所选内容，保留原应用数据。请确认空间充足。" : "将移走所选内容，原应用不再保留这些数据。"
                Text("请确认“\(source?.displayName ?? "来源应用")”已从后台退出。\n\n\(action)\n\n请保持 WCMigrate 在前台，暂存期间不要卸载它。核对暂存数据后再处理原应用。")
            }
            .onChange(of: tour.step) { _, step in if let step { withAnimation { proxy.scrollTo(step.rawValue, anchor: .center) } } }
        }
    }
}

struct StagedDataDetail: View {
    @State private var deleteConfirm = false
    @State private var resumeConfirm = false
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: AppStore
    var id: UUID
    @State private var picker = false
    @State private var target: AppInstance?
    @State private var confirm = false
    private var record: StagedData? { store.stagedData.first { $0.id == id } }
    var body: some View {
        List {
            if let record {
                Section {
                    InfoRow(title: "原应用", value: record.application.displayName + " · " + record.application.bundleIdentifier)
                    if let identifier = record.accountIdentifier, !identifier.isEmpty {
                        InfoRow(title: "微信身份", value: identifier)
                    }
                    InfoRow(title: "状态", value: record.state.title)
                    if let directoryName = record.directoryName { InfoRow(title: "暂存目录", value: directoryName) }
                    InfoRow(title: "原文件处理", value: record.keepSource ? "复制，保留原数据" : "移动，成功项目移出原应用")
                    if record.state == .stored || record.state == .returned {
                        if record.selectedRootsOnly == true {
                            InfoRow(title: "所选路径", value: "\(record.selections.count) 条 · 未统计子文件")
                        } else {
                            InfoRow(title: "任务文件统计", value: "\(record.files) 个文件 · " + byteText(record.bytes))
                        }
                    }
                }
                Section("对应路径") { ForEach(record.selections, id: \.self) { Text($0).font(.subheadline.monospaced()) } }
                if record.state == .deleting {
                    Section {
                        Text("上次删除未完成，此记录不能继续迁移。请重试删除。")
                        Button("重试删除", systemImage: "trash", role: .destructive) { deleteConfirm = true }.disabled(store.busy || store.scanning)
                    }
                } else if record.state == .incoming || record.state == .returning {
                    Section {
                        Text("不要删除或打开正在操作的应用，也不要手动改动暂存目录。两边可能只完成了部分路径，继续时会先核对原任务。").font(.footnote).foregroundStyle(.secondary)
                        Button("核对并继续未完成任务") { resumeConfirm = true }.disabled(store.busy || store.scanning)
                        Button("删除未完成暂存", systemImage: "trash", role: .destructive) { deleteConfirm = true }.disabled(store.busy || store.scanning)
                    }
                } else if record.state == .stored {
                    Section {
                        Text("所选路径已迁入。请先核对暂存数据并保留独立备份，再处理旧微信。请选择新应用迁回，WCMigrate 保持前台。").font(.footnote).foregroundStyle(.secondary)
                        Button { picker = true } label: {
                            HStack { Text(target?.displayName ?? "选择重装后的应用"); Spacer(); Image(systemName: "chevron.right").font(.caption) }.frame(minHeight: 44).contentShape(Rectangle())
                        }
                        Button("检查并迁回") { confirm = true }.disabled(target == nil || store.busy || store.scanning)
                    } header: { Text("迁回应用") } footer: {
                        Text("按原相对路径互换。目标现有内容会移入本记录的暂存目录，暂存的数据进入目标应用；不会把两个微信的数据库拼接。")
                    }
                } else {
                    Section {
                        Label("请打开目标应用核对数据", systemImage: "checkmark.circle").foregroundStyle(Color.xctAccent)
                        Text("迁回任务已完成路径核对，不代表应用内数据一定兼容。暂存目录现在存放目标原有内容，可能为空；不要当成原聊天记录再次恢复。").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }.navigationTitle("暂存详情").navigationBarTitleDisplayMode(.inline)
            .task { await store.refreshRecords() }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("删除", systemImage: "trash", role: .destructive) { deleteConfirm = true }.disabled(store.busy || store.scanning) } }
            .sheet(isPresented: $picker) { StagingApplicationPicker { target = $0; picker = false } }
            .alert("将暂存数据迁回所选应用？", isPresented: $confirm) {
                Button("开始迁回", role: .destructive) { if let record, let target { Task { await store.returnStagedData(record, to: target) } } }
                Button("取消", role: .cancel) {}
            } message: {
                Text("请确认“\(target?.displayName ?? "目标应用")”已从后台退出。\n\n所选路径将与目标互换，目标原有内容会移入暂存区。仅核对所选路径，不逐个检查子文件。请保持 WCMigrate 在前台。")
            }
            .alert("继续未完成的任务？", isPresented: $resumeConfirm) {
                Button("确认继续", role: .destructive) {
                    if let record, record.state == .incoming || record.state == .returning { store.resumeStagedData(record) }
                }
                Button("取消", role: .cancel) {}
            } message: {
                let app = record?.state == .incoming ? record?.application.displayName : record?.returnTarget?.displayName
                Text("请确认“\(app ?? "相关应用")”已从后台退出。将核对原任务后继续处理剩余路径。请保持 WCMigrate 在前台，不要改动暂存目录。")
            }
            .alert("删除暂存记录？", isPresented: $deleteConfirm) {
                Button("删除暂存数据", role: .destructive) { if let record { Task { if await store.deleteStagedData(record) { dismiss() } } } }
                Button("取消", role: .cancel) {}
            } message: { Text("这会永久删除本记录的暂存文件和续传记录，不会自动迁回。若暂存时关闭了保留原数据，暂存区可能是唯一副本，请确认不再需要。") }
    }
}

struct StagingApplicationPicker: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var select: (AppInstance) -> Void
    @State private var search = ""
    @State private var scanComplete = false
    @State private var scanSucceeded = false
    private var apps: [AppInstance] {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-ui-demo") {
            return store.instances.filter { $0.origin.hasPrefix("独立测试") }
        }
        #endif
        return AppInstance.prioritized(store.instances.filter { app in
            let path = app.root.resolvingSymlinksInPath().path
            let own = NSHomeDirectory()
            return path != own && !path.hasPrefix(own + "/") &&
                (search.isEmpty || app.displayName.localizedCaseInsensitiveContains(search) || app.bundleIdentifier.localizedCaseInsensitiveContains(search))
        })
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if !scanComplete || store.scanning {
                        HStack(spacing: 10) { ProgressView(); Text("正在重新检测本机应用…").foregroundStyle(.secondary) }
                    } else if scanSucceeded {
                        ForEach(apps) { app in Button { select(app) } label: { InstanceRow(instance: app) }.buttonStyle(.plain) }
                        if apps.isEmpty { Text("没有可选应用。").foregroundStyle(.secondary) }
                    } else {
                        Text("检测未完成，请重试；当前不显示缓存的应用列表。").foregroundStyle(.secondary)
                    }
                }
                Section {
                    Button(store.scanning ? "正在检测…" : "重新检测应用") {
                        scanComplete = false
                        Task { scanSucceeded = await store.discover(); scanComplete = true }
                    }.disabled(store.scanning || store.busy)
                }
            }.navigationTitle("选择应用").navigationBarTitleDisplayMode(.inline)
                .searchable(text: $search, prompt: "名称或 Bundle ID")
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } }
                .task {
                    #if DEBUG && targetEnvironment(simulator)
                    if ProcessInfo.processInfo.arguments.contains("-ui-demo") {
                        scanSucceeded = true; scanComplete = true; return
                    }
                    #endif
                    scanComplete = false
                    scanSucceeded = await store.discover()
                    scanComplete = true
                }
        }
    }
}
