import AppKit
import SwiftUI

struct Message:Identifiable,Codable {
    var id=UUID(), date=Date()
    let mine:Bool, text:String
}

@MainActor final class Conversation:ObservableObject {
    @Published var history=[Message]()
    @Published var key=""
    @Published var online=false
    @Published private(set) var saved=false
    @Published var keyError=""
    private let vault=LocalKey()
    private let onlinePreference="useSavedDeepSeek"
    @Published var busy=false
    @Published var warning=""
    @Published var input=""
    @Published var settings=false
    @Published var confirm=false
    @Published var undoable=false
    private var session=[[String:String]]()
    private var request:Task<Void,Never>?
    private var undoBuffer=[Message]()
    private var revision=UUID()
    private let folder=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Yana")
    private var file:URL {folder.appendingPathComponent("history.json")}
    init(){
        loadKey()
        if let data=try? Data(contentsOf:file),let stored=try? JSONDecoder().decode([Message].self,from:data) {
            history=stored;purge()
        }
    }
    func loadKey() {
        do {
            if let stored=try vault.read() {
                key=stored
                saved=true
                online=UserDefaults.standard.bool(forKey:onlinePreference)
            }
            keyError=""
        } catch {keyError=error.localizedDescription}
    }
    var token:String {key.trimmingCharacters(in:.whitespacesAndNewlines)}
    func setOnline(_ active:Bool) {
        if active && !KeyTransfer.valid(token) {keyError=KeyProblem.invalidKey.localizedDescription;return}
        online=active
        if saved {UserDefaults.standard.set(active,forKey:onlinePreference)}
        if !active {
            stop()
            if !saved {key=""}
        }
        keyError=""
    }
    func remember(_ value:String, imported:Bool=false) throws {
        try vault.save(value,replacing:saved)
        if imported {stop();online=false}
        key=value
        saved=true
        keyError=""
        UserDefaults.standard.set(online,forKey:onlinePreference)
    }
    func forget() {
        do {
            try vault.remove()
            saved=false;key="";setOnline(false)
            UserDefaults.standard.removeObject(forKey:onlinePreference)
        } catch {keyError=error.localizedDescription}
    }
    func purge() {
        let cutoff=Date().addingTimeInterval(-604800)
        if history.contains(where:{$0.date<cutoff}) {
            history.removeAll{$0.date<cutoff};session=[];save()
        }
    }
    func save() {
        let fm=FileManager.default
        do {
            if history.isEmpty {
                if fm.fileExists(atPath:file.path) {try fm.removeItem(at:file)}
            } else {
                try fm.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
                try JSONEncoder().encode(history).write(to:file,options:.atomic)
            }
            warning=""
        } catch {warning="本地记录更新失败，请检查存储权限。"}
    }
    func stop(){
        request?.cancel();request=nil;busy=false;session=[]
    }
    func clear(){
        stop();undoBuffer=history;undoable=true;history=[];save()
        let now=UUID();revision=now
        DispatchQueue.main.asyncAfter(deadline:.now()+8) { [weak self] in
            guard let self=self,self.revision==now else{return}
            self.undoable=false;self.undoBuffer=[]
        }
    }
    func undo() {history=undoBuffer+history;undoBuffer=[];undoable=false;purge();save()}
    func reply(_ text:String) {history.append(Message(mine:false,text:text));busy=false;save()}
    func send(_ input:String) {
        let text=String(input.trimmingCharacters(in:.whitespacesAndNewlines).prefix(1200))
        let token=self.token
        guard !text.isEmpty && !busy else{return}
        guard token.isEmpty || !text.contains(token) else {
            warning="消息包含 API Key，已阻止发送和保存。"
            return
        }
        purge()
        history.append(Message(mine:true,text:text));save()
        func contains(_ terms:[String])->Bool {terms.contains{text.localizedCaseInsensitiveContains($0)}}
        if contains(["自杀","想死","不想活","自伤","自残","结束生命","kill myself","suicide"]) {
            reply("听起来你现在很痛苦。请尽快联系身边信任的人和专业人员。如果有眼前的危险，请立刻联系当地急救服务。");return
        }
        if contains(["用药","诊断","吃什么药","法律意见","处方","剂量","起诉"]) {
            reply("这件事我拿不准，找相应的专业人士确认会更稳妥。我在这儿陪你。");return
        }
        guard online && !token.isEmpty else {
            if contains(["累","困","加班","辛苦"]) {reply("辛苦啦。要跟我一起伸个懒腰吗？")}
            else if contains(["难过","烦","哭","焦虑","不开心"]) {reply("嗯……我在听。你可以慢慢说。")}
            else if contains(["咖啡","喝"]) {reply("我刚捧了一杯热咖啡，手心都暖了。你喜欢喝什么？")}
            else if contains(["早安","你好","hi","hello"]) {reply("嗨，我是 Yana。今天也一起过吧。")}
            else if contains(["晚安","睡觉"]) {reply("晚安呀。小被子盖好，明天见。")}
            else {reply(["嗯，听到啦。我陪你待一会儿。","想再跟我讲一点吗？","我在呢。慢慢说就好。"].randomElement()!)}
            return
        }
        busy=true
        let system=["role":"system","content":"你是桌宠 Yana，喜欢咖啡、发呆、宅家和漂亮的东西，温柔慢热。用自然中文陪伴，回答不超过80字。不说教，不编造外界信息或系统操作。不给医疗法律等专业意见。心理危机仅安抚并建议及时联系专业帮助，结束该话题。"]
        let turn=["role":"user","content":text]
        var req=URLRequest(url:URL(string:"https://api.deepseek.com/chat/completions")!,timeoutInterval:8)
        req.httpMethod="POST";req.setValue("Bearer "+token,forHTTPHeaderField:"Authorization")
        req.setValue("application/json",forHTTPHeaderField:"Content-Type")
        req.httpBody=try? JSONSerialization.data(withJSONObject:["model":"deepseek-flash","messages":[system]+session+[turn],"thinking":["type":"disabled"],"max_tokens":220])
        request=Task {
            let config=URLSessionConfiguration.ephemeral
            config.timeoutIntervalForResource=8
            let client=URLSession(configuration:config)
            defer { client.invalidateAndCancel() }
            do {
                let (data,response)=try await client.data(for:req)
                guard !Task.isCancelled else{return}
                guard (response as? HTTPURLResponse)?.statusCode==200,
                      let obj=try JSONSerialization.jsonObject(with:data) as? [String:Any],
                      let rows=obj["choices"] as? [[String:Any]],
                      let answer=rows.first?["message"] as? [String:Any],
                      let raw=answer["content"] as? String,
                      !raw.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,
                      !raw.contains(token) else {throw URLError(.badServerResponse)}
                let line=String(raw.trimmingCharacters(in:.whitespacesAndNewlines).prefix(80))
                session=Array((session+[turn,["role":"assistant","content":line]]).suffix(20))
                reply(line)
            } catch {
                if !Task.isCancelled {reply("Yana 现在没法确定，先陪你待一会儿")}
            }
        }
    }
}

struct Chat: View {
    @StateObject private var model=Conversation()
    let face=NSImage(cgImage:Original.stills[.idle]!,size:NSSize(width:50,height:46))
    let dark=Color(red:0.28,green:0.16,blue:0.14)
    let accent=Color(red:0.68,green:0.30,blue:0.24)
    var body:some View {
        VStack(spacing:0) {
            HStack(spacing:12) {
                Image(nsImage:face).resizable().scaledToFit().frame(width:52,height:50)
                VStack(alignment:.leading,spacing:4){
                    Text("Yana").font(.system(size:20,weight:.semibold,design:.rounded))
                    Text(model.online ? "DeepSeek 已启用":"离线陪伴 · 预设短句").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if model.settings {
                    Button("完成"){model.settings=false}.foregroundColor(accent)
                } else {
                    Button {model.settings=true} label:{ Image(systemName:"slider.horizontal.3").padding(6) }.help("聊天设置")
                    Button {model.confirm=true} label:{Image(systemName:"trash").padding(6)}.disabled(model.history.isEmpty).help("清空记录")
                }
            }.padding(.horizontal,16).padding(.vertical,10).buttonStyle(.plain)
            Divider()
            if model.settings {
                KeySettings(model:model)
            } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing:12) {
                        if model.history.isEmpty {bubble("嗨，我是 Yana。刚刚在发呆呢。",false)}
                        ForEach(model.history){msg in bubble(msg.text,msg.mine).id(msg.id)}
                        if model.busy {ProgressView().controlSize(.small)}
                    }.padding(16)
                }.onChange(of:model.history.last?.id){ id in if let id=id {proxy.scrollTo(id,anchor:.bottom)} }
                .onAppear{ if let id=model.history.last?.id {proxy.scrollTo(id,anchor:.bottom)} }
            }
            if !model.warning.isEmpty { Text(model.warning).foregroundColor(.red) }
            HStack {
                Text("仅在本机保存 7 天").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if model.undoable { Button("撤销清空"){model.undo()}.buttonStyle(.plain).foregroundColor(accent) }
            }.padding(.horizontal,18)
            HStack {
                TextField("说点什么吧…",text:$model.input).textFieldStyle(.plain).onSubmit(send)
                Button(action:send){Image(systemName:"arrow.up.circle.fill").font(.title).foregroundColor(accent)}.buttonStyle(.plain).disabled(model.busy)
            }.padding(12).background(.white,in:RoundedRectangle(cornerRadius:17)).padding(14)
            }
        }.frame(width:365,height:490).background(Color(red:1,green:0.957,blue:0.926))
            .foregroundColor(dark).tint(accent).preferredColorScheme(.light)
            .alert("清空本机聊天记录？",isPresented:$model.confirm) {
                Button("取消",role:.cancel){}
                Button("清空",role:.destructive){model.clear()}
            } message:{Text("清空后 8 秒内可以撤销。")}
            .onReceive(Timer.publish(every:60,on:.main,in:.common).autoconnect()){_ in model.purge()}
    }
    func send(){guard !model.busy else{return};model.send(model.input);model.input=""}
    func bubble(_ text:String,_ mine:Bool)->some View {
        HStack {
            if mine {Spacer(minLength:40)}
            Text(text).textSelection(.enabled).lineSpacing(3).padding(12).background(mine ? Color(red:1,green:0.82,blue:0.77):.white,in:RoundedRectangle(cornerRadius:15))
            if !mine {Spacer(minLength:40)}
        }
    }
}
@MainActor func makeChat()->NSWindow {
    let window=NSWindow(contentRect:NSRect(x:0,y:0,width:365,height:490),styleMask:[.titled,.closable],backing:.buffered,defer:false)
    window.title="Yana";window.isReleasedWhenClosed=false;window.level = .floating
    window.contentView=NSHostingView(rootView:Chat())
    return window
}
