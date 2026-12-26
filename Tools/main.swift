import AppKit
import ImageIO

func save(_ img:CGImage,_ name:String) {
    let dst=CGImageDestinationCreateWithURL(URL(fileURLWithPath:name) as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(dst,img,nil)
    precondition(CGImageDestinationFinalize(dst))
}
Original.base=URL(fileURLWithPath:"Assets/Originals")
let renderer=Renderer()
let args=CommandLine.arguments
if args.contains("--socks") {
    for act in [Act.walk,.run] {
        let c=bitmap(1440,1000)
        for j in 0..<12 {
            let pose=Pose(action:act,time:CGFloat(j)*act.period/12,facing:-1)
            let im=renderer.frame(pose,820)
            let dest=CGRect(x:j%3*480,y:(3-j/3)*250,width:480,height:250)
            c.setFillColor(color(j<6 ? 0xfff4ea:0x516476));c.fill(dest)
            let crop=im.cropping(to:CGRect(x:154,y:548,width:480,height:250))!
            c.draw(crop,in:dest)
        }
        save(c.makeImage()!,".build/socks-"+act.rawValue+".png")
    }
} else if args.contains("--steps") {
    let c=bitmap(1440,720)
    c.setFillColor(color(0xfff4ea)); c.fill(CGRect(x:0,y:0,width:1440,height:720))
    let samples=18
    for j in 0..<samples {
        let x=j%3*480,y=(5-j/3)*120
        c.setFillColor(color(0x689082))
        c.fill(CGRect(x:x,y:y+11,width:480,height:1))
        let time=CGFloat(j)/CGFloat(samples-1)*Act.walk.period/2
        let frame=renderer.frame(Pose(action:.walk,time:time,facing:-1),480)
        let crop=frame.cropping(to:CGRect(x:80,y:345,width:320,height:120))!
        let delta=(Act.walk.period/4-time)*Act.walk.speed*1.5
        c.draw(crop,in:CGRect(x:CGFloat(x+80)+delta,y:CGFloat(y),width:320,height:120))
    }
    save(c.makeImage()!,".build/walk-steps.png")
} else if args.contains("--walk") {
    let w=480,h=324
    for n in 0..<Int((Act.walk.period*Act.walk.frameRate).rounded()) {
        autoreleasepool {
            let c=bitmap(w,h)
            c.setFillColor(color(0xfff4ea));c.fill(CGRect(x:0,y:0,width:w,height:h))
            c.setFillColor(color(0xedd7c6))
            c.fill(CGRect(x:0,y:21,width:w,height:1))
            let t=CGFloat(n)/Act.walk.frameRate
            let period=Act.walk.speed*Act.walk.period/3
            for j in -4...12 {
                c.fill(CGRect(x:CGFloat(j)*period+t*Act.walk.speed,y:16,width:8,height:2))
            }
            let frame=renderer.frame(Pose(action:.walk,time:t,facing:-1),640)
            c.draw(frame,in:CGRect(x:80,y:0,width:320,height:320))
            FileHandle.standardOutput.write(Data(bytes:c.data!,count:w*h*4))
        }
    }
} else if args.contains("--coffee") {
    let size=420
    for n in 0..<180 {
        autoreleasepool {
            let c=bitmap(size,size)
            let box=CGRect(x:0,y:0,width:size,height:size)
            c.setFillColor(color(0xfff4eb));c.fill(box)
            let frame=renderer.frame(Pose(action:.coffee,time:CGFloat(n)/30),size)
            c.draw(frame,in:box)
            FileHandle.standardOutput.write(Data(bytes:c.data!,count:size*size*4))
        }
    }
} else if args.contains("--matte") {
    let size=380
    for bg in [0x111114,0x367893] {
        let c=bitmap(size*4,size*4)
        c.setFillColor(color(bg));c.fill(CGRect(x:0,y:0,width:size*4,height:size*4))
        for (i,act) in Act.groups.flatMap({$0}).enumerated() {
            let frame=renderer.frame(Pose(action:act,time:act.period*0.30),size)
            c.draw(frame,in:CGRect(x:i%4*size,y:(3-i/4)*size,width:size,height:size))
        }
        save(c.makeImage()!,bg==0x111114 ? ".build/black.png":".build/teal.png")
    }
} else if args.contains("--stickers") {
    for act in Act.groups[2] {
        let url=URL(fileURLWithPath:"dist/表情包/"+(act == .love ? "爱你哦":act.rawValue)+".gif")
        let count=Int((act.period*15).rounded())
        let gif=CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,count,nil)!
        CGImageDestinationSetProperties(gif,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        for i in 0..<count {
            let image=renderer.frame(Pose(action:act,time:CGFloat(i)*act.period/CGFloat(count)),320)
            CGImageDestinationAddImage(gif,image,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:act.period/CGFloat(count)]] as CFDictionary)
        }
        precondition(CGImageDestinationFinalize(gif))
    }
} else if args.contains("--card") { for (act,img) in Card.images { save(img,".build/card-"+act.rawValue+".png") } } else if args.contains("--detail") {
    save(renderer.stills[.coffee]!,".build/coffee-source.png")
    for act in [Act.meal,.tablet,.coffee] {
        let c=bitmap(4*340,3*340)
        c.setFillColor(color(0xfff4e9));c.fill(CGRect(x:0,y:0,width:1360,height:1020))
        for j in 0..<12 {
            let img=renderer.frame(Pose(action:act,time:act.period*CGFloat(j)/12,facing:-1),480)
            let crop=img
            c.draw(crop,in:CGRect(x:j%4*340,y:(2-j/4)*340,width:340,height:340))
        }
        save(c.makeImage()!,".build/detail-"+act.rawValue+".png")
    }
} else if args.contains("--nap") {for j in 0...1 { save(renderer.frame(Pose(action:.sleep,time:CGFloat(j)*1.872),560),".build/nap-\(j).png") }} else if args.contains("--check") { testCycles(renderer) } else if args.contains("--icon") {
    let c=bitmap(1024,1024)
    c.setFillColor(color(0xffe4d8))
    c.addPath(CGPath(roundedRect:CGRect(x:90,y:90,width:844,height:844),cornerWidth:194,cornerHeight:194,transform:nil)); c.fillPath()
    c.draw(renderer.stills[.idle]!,in:CGRect(x:95,y:122,width:834,height:774))
    save(c.makeImage()!,".build/icon.png")
} else if args.contains("--breathing") {
    for i in 0..<96 {
        let img=renderer.frame(Pose(action:.sleep,time:CGFloat(i)/20),416)
        let c=bitmap(416,416)
        c.setFillColor(color(0xfff6ee));c.fill(CGRect(x:0,y:0,width:416,height:416))
        c.draw(img,in:CGRect(x:0,y:0,width:416,height:416))
        FileHandle.standardOutput.write(Data(bytes:c.data!,count:416*416*4))
    }
} else if args.contains("--film") || args.contains("--daily") || args.contains("--moods") {
    let daily=args.contains("--daily")
    let moods=args.contains("--moods")
    let actions:[Act]=daily ? Act.groups[0] : (moods ? Act.groups[2]:[.walk,.run,.yoga,.work])
    let size=moods || daily ? 240:320, columns=moods || daily ? 3:2
    let w=size*columns,h=daily ? size:size*2
    let duration=moods ? 6:(daily ? 6:8)
    for i in 0..<(duration*24) {
        autoreleasepool {
            let c=bitmap(w,h)
            c.setFillColor(color(0xfff3e9))
            c.fill(CGRect(x:0,y:0,width:w,height:h))
            for (j,act) in actions.enumerated() {
                let t=CGFloat(i)/24
                let cycles=(CGFloat(duration)/act.period).rounded()
                let previewTime=t*cycles*act.period/CGFloat(duration)
                let frame=renderer.frame(Pose(action:act,time:previewTime),size)
                c.draw(frame,in:CGRect(x:j%columns*size,y:h-size-(j/columns)*size,width:size,height:size))
            }
            let data=Data(bytes:c.data!,count:w*h*4)
            FileHandle.standardOutput.write(data)
        }
    }
} else {
    let c=bitmap(1280,1600)
    c.setFillColor(color(0xfff3e9));c.fill(CGRect(x:0,y:0,width:1280,height:960))
    c.setFillColor(color(0x67757a));c.fill(CGRect(x:0,y:960,width:1280,height:640))
    for j in 0..<20 {
        let list:[Act]=[.walk,.run,.yoga,.coffee,.idle,.meal,.tablet,.sleep]
        let act=list[j/4<4 ? j/4 : j-12]
        let t=CGFloat(j%4)*act.period*0.25
        let img=renderer.frame(Pose(action:act,time:t),480)
        c.draw(img,in:CGRect(x:j%4*320,y:(4-j/4)*320,width:320,height:320))
    }
    save(c.makeImage()!,".build/check.png")
}
