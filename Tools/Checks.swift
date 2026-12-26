import AppKit

func testCurlTransparency() {
    for (act,img) in Card.images {
        let data=img.dataProvider!.data!
        let pixels=CFDataGetBytePtr(data)!
        for y in 0..<(img.height*3/4) {
            for x in 0..<(img.width/6) {
                for side in [x,img.width-1-x] {
                    let p=pixels+y*img.bytesPerRow+side*4
                    precondition(p[1]<197 || p[2]<184,"paper in "+act.rawValue)
                }
            }
        }
    }
}

// Sample the transitions as well as the displayed frames. Verify each
// half-stride independently so an early heel lift cannot hide behind the other leg.
func testWalkSupport() {
    var flatFrames=0
    var maxClearance:CGFloat=0
    for frame in 0..<720 {
        let phase=CGFloat(frame)/720
        let st=Step(Pose(action:.walk,time:phase*Act.walk.period))
        let feet=[st.foot(near:true),st.foot(near:false)]
        let flat=feet.filter { $0.planted && abs($0.angle)<0.0001 }
        precondition(!flat.isEmpty,"both feet rolled up")
        if abs(feet[0].angle)<0.0001 && feet[0].planted { flatFrames+=1 }
        for foot in feet {
            let gap=613-st.height-foot.contact.y
            maxClearance=max(maxClearance,gap)
            precondition(gap >= -0.01 && gap<26)
            precondition(abs(foot.angle)<(foot.planted ? 0.1:0.18),"excessive shoe pitch")
            if foot.planted {precondition(abs(gap)<0.01)}
        }
    }
    precondition(maxClearance>22,"dragging swing foot")
    print("walk support",flatFrames,"flat samples per foot / 720")
}

func testCycles(_ renderer:Renderer) {
    testWalkSupport()
    testCurlTransparency()
    let width=Int(ProcessInfo.processInfo.environment["PREVIEW_SIZE"] ?? "200") ?? 200
    var total=0, biggestDetached=0, borderClips=0, maxDrift:CGFloat=0
    let actions:[Act]=[.walk,.walk,.run,.run,.yoga,.work,.idle,.sleep]+Act.groups[0]+Act.groups[2]
    precondition(Set(actions)==Set(Act.allCases))
    let sheet=bitmap(8*width,actions.count*width)
    for (row,act) in actions.enumerated() {
        var stanceBaseline:Data?
        let count=act == .yoga ? 240 : (act == .coffee ? 180:96)
        let sign:CGFloat=row%2==0 ? 1:-1
        var points=[CGFloat]()
        var rowFragment=0
        for n in 0..<count {
            let t=CGFloat(n)*act.period/CGFloat(count)
            let pose=Pose(action:act,time:t,facing:sign)
            if act.speed>0 {
                let step=Step(pose),f=step.foot(near:true)
                for foot in [f,step.foot(near:false)] {
                    let calf=foot.knee-foot.ankle
                    let center=P(0,-35).applying(foot.shinFrame)
                    let expected=foot.ankle+calf*(35/calf.length)
                    precondition((center-expected).length<0.01,"sock slipped off shin")
                }
                if f.planted {
                    points.append((f.contact.x-f.pivot.x)*Profile.scale-t*act.speed)
                }
            }
            if act == .yoga {
                let bag=Satchel(pose.cycle)
                precondition(abs((bag.shoulder-bag.ring).length-64)<0.001)
            }
            if act == .coffee {
                let sip=Sip(pose)
                precondition(sip.point(P(72,59)).y>162, "lid above chin")
                precondition(sip.tip.y>=134 && sip.bend.y>=148)
                if (0.41...0.64).contains(pose.phase) {
                    precondition((sip.tip-P(125.5,134)).length<0.01, "straw off lip")
                }
            }
            if act == .walk {
                let st=Step(pose)
                let foot=st.foot(near:true)
                precondition(foot.contact.y+st.height <= 613.01)
                precondition(foot.planted || st.foot(near:false).planted)
            }
            let img=renderer.frame(pose,width)
            let data=img.dataProvider!.data!
            let b=CFDataGetBytePtr(data)!
            if act == .coffee {
                // Below the sweater, only the cup and sleeve on the left may remain.
                for y in (width*93/100)..<width {
                    for x in (width/2)..<width {
                        precondition(b[y*img.bytesPerRow+4*x+3] == 0, "coffee shadow returned")
                    }
                }
            }
            if act == .yoga || act == .sleep {
                // Socks, legs and soles must be identical throughout the entire bend.
                let start=Int(Double(width)*(act == .sleep ? 0.82:0.73))*width*4
                let bottom=Data(bytes:b.advanced(by:start),count:4*width*width-start)
                if let baseline=stanceBaseline { precondition(bottom==baseline,"stance shifted") }
                else {stanceBaseline=bottom}
            }
            var solid=[Bool](repeating:false,count:width*width)
            var clipped=false
            for k in 0..<solid.count {
                if b[4*k+3]<155 { continue }
                solid[k]=true
                if k%width==0 || k%width==width-1 || k<width || k>=width*(width-1) {clipped=true}
            }
            if clipped {borderClips+=1}
            var areas=[Int]()
            for k in 0..<solid.count where solid[k] {
                var area=0,stack=[k]
                solid[k]=false
                while let j=stack.popLast() {
                    area+=1
                    for v in [j-1,j+1,j+width,j-width] where v>=0 && v<solid.count && solid[v] {
                        solid[v]=false;stack.append(v)
                    }
                }
                areas.append(area)
            }
            areas.sort(by:>)
            precondition(areas.first ?? 0 > width*width/10)
            let frag=areas.dropFirst().first ?? 0
            rowFragment=max(frag,rowFragment)
            total+=1
            let column=n*8/count
            if n==0 || (n-1)*8/count != column {
                let box=CGRect(x:column*width,y:(actions.count-1-row)*width,width:width,height:width)
                sheet.setFillColor(color(row%2==0 ? 0x47545d:0xfff4e9))
                sheet.fill(box);sheet.draw(img,in:box)
            }
        }
        let drift=(points.max() ?? 0)-(points.min() ?? 0)
        if act == .sleep {precondition(rowFragment<width*width/60,"nap seam")}
        if act.speed>0 || act == .yoga || act == .coffee {precondition(rowFragment<22,"unexpected detached limb")}
        maxDrift=max(maxDrift,drift)
        biggestDetached=max(biggestDetached,rowFragment)
        print(act.rawValue,sign,"frames",count,"largest secondary area",rowFragment,"contact drift",drift)
    }
    save(sheet.makeImage()!,".build/inspection.png")
    precondition(borderClips == 0 && maxDrift<0.01)
    let turn=renderer.frame(Pose(action:.walk,time:0,turn:true),400)
    save(turn,".build/turn.png")
    print("frames",total,"edge clips",borderClips,"max drift",maxDrift,"max fragment",biggestDetached)
}
