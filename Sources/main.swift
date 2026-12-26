import AppKit

final class PetView:NSView {
    weak var owner:Companion?
    var start=P.zero, atDown=P.zero
    var moved=false
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool {true}
    override func mouseDown(with event:NSEvent) {
        if event.modifierFlags.contains(.control) {rightMouseDown(with:event);return}
        start=window!.convertPoint(toScreen:event.locationInWindow); atDown=window!.frame.origin
        moved=false;owner?.dragging=true
    }
    override func mouseDragged(with event:NSEvent) {
        let delta=window!.convertPoint(toScreen:event.locationInWindow)-start
        moved = moved || delta.length>2 || abs(event.deltaX)+abs(event.deltaY)>2
        if moved { window?.setFrameOrigin(atDown+delta) }
    }
    override func mouseUp(with event:NSEvent) {
        guard let owner=owner,owner.dragging else{return}
        owner.dragging=false
        if moved || (window!.frame.origin-atDown).length>2 { owner.locate() }
        else if event.clickCount>1 {owner.chat()}
        else {owner.pet()}
    }
    override func rightMouseDown(with event:NSEvent) {
        owner?.showActions()
    }
}

final class Companion:NSObject, NSApplicationDelegate {
    let renderer=Renderer()
    let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:200,height:200),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let petView=PetView()
    var item:NSStatusItem!
    var dragging=false,held=false,hidden=false,auto=true
    var action=Act.walk,elapsed:CGFloat=0,limit:CGFloat=6
    var x:CGFloat=0, direction:CGFloat = -1
    var area=CGRect.zero
    var previous=ProcessInfo.processInfo.systemUptime
    var timer:Timer?
    var intro=[Act.run,.yoga,.work]
    var turn:CGFloat=0
    let actions=NSPopover()
    var hoverStart:Double?
    var reaction:CGFloat=0
    var lastFrame=""
    var chatPanel:NSWindow?
    let cache=NSCache<NSString,AnyObject>()
    var size:CGFloat {panel.frame.width}
    func applicationDidFinishLaunching(_ notification:Notification) {
        let editMenu=NSMenu(title:"编辑")
        for (title,selector,key) in [("复制","copy:","c"),("粘贴","paste:","v"),("剪切","cut:","x"),("全选","selectAll:","a"),("撤销","undo:","z"),("关闭","performClose:","w")] {
            editMenu.addItem(withTitle:title,action:NSSelectorFromString(selector),keyEquivalent:key)
        }
        let bar=NSMenu();bar.addItem(NSMenuItem());bar.items[0].submenu=editMenu;NSApp.mainMenu=bar
        cache.totalCostLimit=40*1024*1024
        panel.isOpaque=false;panel.backgroundColor = .clear;panel.hasShadow=false
        panel.hidesOnDeactivate=false; panel.isReleasedWhenClosed=false
        panel.level = .floating;panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.acceptsMouseMovedEvents=false
        petView.wantsLayer=true;petView.owner=self
        petView.toolTip="单击比心 · 双击聊天 · 右键选动作 · 拖动换位置"
        panel.contentView=petView
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.button?.image=NSImage(systemSymbolName:"heart.fill",accessibilityDescription:"Yana")
        item.button?.toolTip="Yana"; item.button?.target=self;item.button?.action=#selector(statusMenu)
        home()
        showFrame()
        panel.orderFrontRegardless()
        timer=Timer.scheduledTimer(withTimeInterval:1/30,repeats:true) { [weak self] _ in self?.tick() }
        timer?.tolerance=0.004
    }
    func applicationDidChangeScreenParameters(_ notification:Notification) {locate()}
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {home();return true}
    @objc func home() {
        guard let screen=NSScreen.main else {return}
        area=screen.visibleFrame
        x=area.maxX-size-36;direction = -1
        panel.setFrameOrigin(P(x,area.minY))
        if hidden {hidePet()}
    }
    func locate() {
        area=(panel.screen ?? NSScreen.main)?.visibleFrame ?? area
        x=max(area.minX,min(panel.frame.minX,area.maxX-size))
        var y=max(area.minY,min(panel.frame.minY,area.maxY-size))
        if y-area.minY<24 {y=area.minY}
        panel.setFrameOrigin(P(x,y))
    }
    func choose(_ act:Act,_ duration:CGFloat) {
        action=act;limit=duration;elapsed=0;reaction=0;turn=0;lastFrame="";showFrame()
    }
    func advance() {
        if !intro.isEmpty {
            let next=intro.removeFirst()
            choose(next,next == .run ? 4 : (next == .yoga ? 8:14))
            return
        }
        let hour=Calendar.current.component(.hour,from:Date())
        var pool:[Act]=[.walk,.yoga,.work,.idle,.run,.coffee,.walk,.tablet,.joy,.love]
        switch hour {
        case 12...13: pool += [.meal,.meal,.sleep,.sleep,.sleep,.sleep]
        case 7...8,18...19: pool += [.meal,.meal]
        case 0...6,22...23: pool += [.idle,.idle]
        case 9...17: pool += [.work,.work,.coffee]
        default: pool += [.yoga,.walk]
        }
        let next=pool.filter{$0 != action}.randomElement()!
        let duration:CGFloat
        switch next {
        case .walk:duration = .random(in:6...13)
        case .run:duration = .random(in:3...6)
        case .yoga:duration = 16
        case .meal,.tablet,.coffee:duration=next.period*2
        case .joy,.love:duration=next.period*2
        case .work,.sleep:duration = .random(in:35...80)
        default: duration = .random(in:10...24)
        }
        choose(next,duration)
    }
    func tick() {
        let now=ProcessInfo.processInfo.systemUptime
        let dt=CGFloat(min(0.09,now-previous));previous=now
        guard !hidden && !dragging && !held && !actions.isShown && chatPanel?.isVisible != true else{return}
        if action.speed>0 && reaction==0 && panel.frame.insetBy(dx:size*0.19,dy:size*0.09).contains(NSEvent.mouseLocation) {
            if hoverStart==nil {hoverStart=now}
            if now - (hoverStart ?? now) < 1.4 {return}
        } else { hoverStart=nil }
        if reaction>0 {
            reaction=max(0,reaction-dt)
        } else if turn>0 {
            turn=max(0,turn-dt)
        } else {
            elapsed+=dt
            if auto && elapsed>=limit { advance() }
            if action.speed>0 {
                // Advance the window by the exact number of rendered steps.
                // Even if a timer tick is late the planted foot stays in place.
                let rate=action.frameRate
                let frames=floor(elapsed*rate)-floor(max(0,elapsed-dt)*rate)
                x+=direction*action.speed*(frames/rate)*size/320
                if x<=area.minX || x>=area.maxX-size {
                    direction = x<=area.minX ? 1:-1
                    turn=0.38
                    x=max(area.minX,min(x,area.maxX-size))
                }
                let scale=panel.backingScaleFactor
                panel.setFrameOrigin(P((x*scale).rounded()/scale,panel.frame.minY))
            }
        }
        showFrame()
    }
    func showFrame() {
        let a=reaction>0 ? Act.love:action
        let t=reaction>0 ? 2.4-reaction:elapsed
        let fps=a.frameRate
        let count=Int((a.period*fps).rounded())
        let index=Int(floor(t*fps)) % count
        let pixels=Int(size*2)
        var pose=Pose(action:a,time:t,facing:a.speed>0 ? direction:1)
        let shouldBlink=pose.blink
        pose.turn=turn>0 && reaction==0
        let key="\(pose.turn)-\(a)-\(index)-\(pose.facing)-\(shouldBlink)-\(pixels)"
        if lastFrame==key {return}
        lastFrame=key
        let img:CGImage
        if let item=cache.object(forKey:key as NSString) {
            img=item as! CGImage
        } else {
            // Quantize motion, keeping blinking on an independent clock.
            pose.time=CGFloat(index)/CGFloat(count)*a.period
            pose.closeEyes=shouldBlink
            img=renderer.frame(pose,pixels)
            cache.setObject(img,forKey:key as NSString,cost:pixels*pixels*4)
        }
        CATransaction.begin();CATransaction.setDisableActions(true)
        petView.layer?.contents=img
        CATransaction.commit()
    }
    func pet() {
        guard !held else{return}
        reaction=2.4;showFrame()
    }
    func showActions() {
        DispatchQueue.main.async {
            if self.actions.isShown {self.actions.close();return}
            self.configureActions()
        }
    }
    @objc func statusMenu() {
        guard let button=item.button else{return}
        menu().popUp(positioning:nil,at:P(0,button.bounds.maxY+4),in:button)
    }
    func menu()->NSMenu {
        let m=NSMenu()
        func add(_ name:String,_ icon:String,_ action:Selector,_ on:Bool=false,_ tag:Int=0) {
            let it=NSMenuItem(title:name,action:action,keyEquivalent:"")
            it.target=self;it.tag=tag;it.state=on ? .on:.off
            it.image=NSImage(systemSymbolName:icon,accessibilityDescription:nil)
            m.addItem(it)
        }
        let label=NSMenuItem(title:"Yana  ·  "+(held ? "已暂停" : action.rawValue),action:nil,keyEquivalent:""); m.addItem(label)
        add("聊一会儿…","bubble.left",#selector(chat))
        add("自由活动","sparkles",#selector(free),auto)
        m.addItem(.separator())
        for (group,acts) in Act.groups.enumerated() {
            let header=NSMenuItem(title:Act.titles[group],action:nil,keyEquivalent:"");header.isEnabled=false;m.addItem(header)
            for a in acts {
                add(a == .love ? "爱你哦 · 比心":a.rawValue,a.symbol,#selector(manual(_:)),!auto && a==action,Act.allCases.firstIndex(of:a)!)
            }
        }
        m.addItem(.separator())
        let sizes=NSMenu()
        for (n,px) in [("小",148),("中",200),("大",272)] {
            let it=NSMenuItem(title:n,action:#selector(resize(_:)),keyEquivalent:"")
            it.target=self;it.tag=px;it.state=Int(size)==px ? .on:.off;sizes.addItem(it)
        }
        add("显示大小","arrow.up.left.and.arrow.down.right",#selector(home));m.items.last?.submenu=sizes
        add("回到桌面右下角","arrow.down.right",#selector(home))
        add(held ? "继续活动":"暂停动作",held ? "play":"pause",#selector(pauseAnimation))
        add(hidden ? "显示 Yana":"隐藏 Yana",hidden ? "eye":"eye.slash",#selector(hidePet))
        m.addItem(.separator())
        add("退出 Yana","power",#selector(quit))
        return m
    }
    @objc func free() {
        if hidden {hidePet()}
        auto=true;held=false;intro=[.run,.yoga,.work];choose(.walk,6)
    }
    @objc func manual(_ sender:NSMenuItem) {
        if hidden {hidePet()}
        auto=false;held=false;choose(Act.allCases[sender.tag],.infinity)
    }
    @objc func resize(_ sender:NSMenuItem) {
        let n=CGFloat(sender.tag)
        panel.setFrame(NSRect(x:panel.frame.midX-n/2,y:panel.frame.minY,width:n,height:n),display:true)
        locate();showFrame()
    }
    @objc func pauseAnimation() { held.toggle() }
    @objc func hidePet() {
        hidden.toggle()
        if hidden {panel.orderOut(nil)} else {panel.orderFrontRegardless()}
    }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func chat() { DispatchQueue.main.async { self.presentChat() } }
    @MainActor func presentChat() {
        if chatPanel==nil {chatPanel=makeChat()}
        guard let win=chatPanel else{return}
        if !win.isVisible {
            win.setFrameOrigin(P(max(area.minX+8,min(x,area.maxX-win.frame.width-8)),min(area.maxY-win.frame.height-8,panel.frame.maxY+4)))
        }
        reaction=0; showFrame()
        NSApp.activate(ignoringOtherApps:true)
        win.makeKeyAndOrderFront(nil)
    }
}
let application=NSApplication.shared
application.setActivationPolicy(.accessory)
let companion=Companion()
application.delegate=companion
application.run()
