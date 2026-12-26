import AppKit
import SwiftUI
import UniformTypeIdentifiers

private typealias LocalState<Value> = SwiftUI.State<Value>
private enum TransferMode: String, Identifiable {
    case exportKey, importKey
    var id: String { rawValue }
}

struct KeySettings: View {
    @ObservedObject var model: Conversation
    @LocalState private var mode: TransferMode?
    @LocalState private var confirmRemoval = false
    @LocalState private var notice = ""
    @LocalState private var encrypted = Data()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("DeepSeek 聊天", systemImage: "bubble.left.and.bubble.right").font(.headline)
                Spacer()
                Toggle("启用 DeepSeek", isOn: Binding(get: { model.online }, set: { active in
                    notice = ""
                    model.setOnline(active)
                })).labelsHidden().toggleStyle(.switch).disabled(model.token.isEmpty)
            }
            Text("开启后，新消息和本次云端对话的最近 10 轮会发给 DeepSeek，使用你的 API 额度。离线记录不会发送。")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 10) {
                if model.saved {
                    Label("已存入本机钥匙串", systemImage: "lock.fill").font(.headline)
                    Text("重启后保留密钥和聊天开关。关闭开关可暂停联网。").font(.callout)
                    Button("移除本机密钥", role: .destructive) { confirmRemoval = true }
                } else {
                    SecureField("DeepSeek API Key", text: $model.key).disabled(model.online)
                        .textFieldStyle(.roundedBorder)
                    Button("存入本机钥匙串") {
                        notice = ""
                        do { try model.remember(model.token) }
                        catch { model.keyError = error.localizedDescription }
                    }.disabled(model.token.isEmpty)
                    Text("未保存的密钥会在关闭联网或退出时清除。").font(.caption).foregroundStyle(.secondary)
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 14))
            Label("换一台 Mac", systemImage: "laptopcomputer").font(.headline)
            Text("只迁移密钥。两台 Mac 可以使用不同的 Apple 账户。").font(.callout)
            HStack(spacing: 12) {
                Button("加密导出…") {
                    notice = ""
                    model.keyError = ""
                    guard KeyTransfer.valid(model.token) else {
                        model.keyError = KeyProblem.invalidKey.localizedDescription
                        return
                    }
                    mode = .exportKey
                }.disabled(model.token.isEmpty)
                Button("导入密钥…") { chooseFile() }
            }
            if !model.keyError.isEmpty {
                Text(model.keyError).foregroundColor(.red).font(.callout)
            } else if !notice.isEmpty {
                Text(notice).foregroundColor(Color(red: 0.16, green: 0.40, blue: 0.32)).font(.callout)
            }
            Spacer(minLength: 0)
        }
        .padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .alert("从这台 Mac 移除密钥？", isPresented: $confirmRemoval) {
            Button("取消", role: .cancel) {}
            Button("移除", role: .destructive) { notice = ""; model.forget() }
        } message: { Text("将关闭云端聊天。另一台 Mac、迁移文件和 DeepSeek 账户中的密钥不受影响。") }
        .sheet(item: $mode, onDismiss: { encrypted = Data() }) { action in
            KeyTransferSheet(model: model, mode: action, encrypted: encrypted, notice: $notice)
        }
    }

    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.title = "选择 Yana 密钥文件"
        panel.prompt = "选择"
        panel.level = .modalPanel
        panel.allowedContentTypes = [UTType(filenameExtension: "yanakey") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        notice = ""
        model.keyError = ""
        do {
            encrypted = try KeyTransfer.read(url)
            mode = .importKey
        } catch { model.keyError = (error as? KeyProblem ?? .storage).localizedDescription }
    }
}

private struct KeyTransferSheet: View {
    @ObservedObject var model: Conversation
    let mode: TransferMode
    let encrypted: Data
    @Binding var notice: String
    @Environment(\.dismiss) private var dismiss
    @LocalState private var password = ""
    @LocalState private var confirmation = ""
    @LocalState private var problem = ""
    @LocalState private var busy = false
    private var exporting: Bool { mode == .exportKey }
    private var submitTitle: String {
        if exporting { return "选择保存位置…" }
        return model.saved || !model.token.isEmpty ? "导入并替换" : "导入并保存"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(exporting ? "加密导出密钥" : "导入密钥", systemImage: "lock.shield")
                .font(.title3.weight(.semibold))
            if exporting {
                Text("请设置独立的迁移口令，至少 12 个字符。另一台 Mac 导入时需要它，请与文件分开保管。")
            } else {
                Text("请输入导出时设置的迁移口令。密钥将存入本机钥匙串，导入后由你开启 DeepSeek。")
                if model.saved || !model.token.isEmpty {
                    Text("导入成功后会替换当前密钥。").fontWeight(.medium)
                }
            }
            SecureField("迁移口令", text: $password)
            if exporting { SecureField("再次输入迁移口令", text: $confirmation) }
            if !problem.isEmpty { Text(problem).foregroundColor(.red).font(.callout) }
            HStack {
                if busy { ProgressView().controlSize(.small) }
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(submitTitle) { transfer() }.keyboardShortcut(.defaultAction)
                    .disabled(password.isEmpty || (exporting && confirmation.isEmpty))
            }
        }
        .textFieldStyle(.roundedBorder).padding(20).frame(width: 330)
        .disabled(busy).interactiveDismissDisabled(busy)
    }

    private func transfer() {
        guard !busy else { return }
        guard KeyTransfer.validPassword(password) else { problem = KeyProblem.password.localizedDescription; return }
        if exporting {
            guard password == confirmation else { problem = "两次输入的口令不一致。"; return }
            guard !password.contains(model.token) else { problem = "请不要用 API Key 作为迁移口令。"; return }
        }
        var destination: URL?
        if exporting {
            let panel = NSSavePanel()
            panel.level = .modalPanel
            panel.nameFieldStringValue = "Yana.yanakey"
            panel.allowedContentTypes = [UTType(filenameExtension: "yanakey") ?? .data]
            panel.title = "保存加密密钥"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            destination = url
        }
        busy = true
        problem = ""
        let pass = password, data = encrypted, token = model.token
        Task { @MainActor in
            defer { busy = false }
            do {
                if let url = destination {
                    try await Task.detached {
                        let sealed = try KeyTransfer.encrypt(token, password: pass)
                        try sealed.write(to: url, options: .atomic)
                    }.value
                    notice = "已导出。请将文件传到另一台 Mac，导入后删除多余副本。"
                } else {
                    let value = try await Task.detached { try KeyTransfer.decrypt(data, password: pass) }.value
                    try model.remember(value, imported: true)
                    notice = "导入成功。打开上方开关即可使用 DeepSeek。"
                }
                password = ""
                confirmation = ""
                dismiss()
            } catch { problem = (error as? KeyProblem ?? .storage).localizedDescription }
        }
    }
}
