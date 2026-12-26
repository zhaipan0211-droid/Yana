import SwiftUI

extension Companion {
    @MainActor func configureActions() {
        let choices=Actions(app:self,selection:ActionSelection(action))
        actions.contentViewController=NSHostingController(rootView:choices)
        actions.behavior = .transient
        actions.animates=false
        actions.show(relativeTo:petView.bounds.insetBy(dx:16,dy:10),of:petView,preferredEdge:panel.frame.maxY+370<area.maxY ? .maxY:.minY)
    }
}
final class ActionSelection:ObservableObject {
    @Published var group:Int
    init(_ action:Act) { group=Act.groups.firstIndex{ $0.contains(action) } ?? 0 }
}
struct Actions:View {
    unowned let app:Companion
    @ObservedObject var selection:ActionSelection
    var group:Int {selection.group}
    let ink=Color(red:0.28,green:0.16,blue:0.14)
    let berry=Color(red:0.65,green:0.29,blue:0.24)
    func perform(_ work:()->Void) {app.actions.close();work()}
    var body:some View {
        VStack(spacing:10) {
            HStack {
                Text("Yana").font(.system(size:18,weight:.semibold,design:.rounded))
                Text(app.held ? "已暂停" : app.action.rawValue).font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button {perform {app.chat()}} label:{
                    Label("聊一会儿",systemImage:"bubble.left").font(.callout.weight(.medium)).foregroundColor(berry)
                }
            }
            Picker("动作分类",selection:$selection.group) {
                ForEach(Act.titles.indices,id:\.self) { n in Text(Act.titles[n]).tag(n) }
            }.pickerStyle(.segmented).labelsHidden()
            let columns = 3
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:6),count:columns),spacing:6) {
                ForEach(Act.groups[group],id:\.rawValue) { a in
                    Button {
                        let item=NSMenuItem()
                        item.tag=Act.allCases.firstIndex(of:a)!
                        perform {app.manual(item)}
                    } label:{
                        VStack(spacing:3) {
                            Image(decorative:app.renderer.frame(Pose(action:a,time:(a == .coffee ? 0.5:0.16)*a.period),144),scale:2)
                                .resizable().scaledToFit().frame(width:52,height:52)
                            Text(a == .love ? "爱你哦 · 比心" : a.rawValue).font(.system(size:12,weight:.medium))
                        }.frame(maxWidth:.infinity).frame(height:82)
                         .background(!app.auto && a==app.action ? Color(red:1,green:0.83,blue:0.76):.white.opacity(0.82),in:RoundedRectangle(cornerRadius:13))
                    }.help("保持"+a.rawValue)
                }
            }
            HStack {
                Button {perform {app.free()}} label:{
                    Label("自由活动",systemImage:app.auto ? "checkmark.circle.fill":"sparkles").foregroundColor(berry)
                }
                Spacer()
                Button {perform {app.pauseAnimation()}} label:{Label(app.held ? "继续":"暂停",systemImage:app.held ? "play":"pause")}
                Button {perform {app.hidePet()}} label:{Label("隐藏",systemImage:"eye.slash")}
            }.font(.callout).padding(.vertical,4)
            Divider()
            HStack(spacing:12) {
                Text("大小").foregroundColor(.secondary)
                ForEach([148,200,272],id:\.self) { px in
                    Button(px==148 ? "小":(px==200 ? "中":"大")) {
                        let item=NSMenuItem();item.tag=px
                        perform{app.resize(item)}
                    }.frame(width:23,height:21).background(Int(app.size)==px ? Color.white:Color.clear,in:Capsule())
                }
                Spacer()
                Button("归位"){perform{app.home()}}
                Button("退出"){perform{app.quit()}}
            }.font(.callout)
        }.buttonStyle(.plain).frame(width:290).padding(15)
        .foregroundColor(ink).background(Color(red:1,green:0.954,blue:0.916)).preferredColorScheme(.light)
    }
}
