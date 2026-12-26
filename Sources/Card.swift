import AppKit

enum Card {
    static let images:[Act:CGImage] = [
        .meal:cut(1640,144,251,290),
        .tablet:cut(1938,147,256,267),
        .joy:cut(105,991,330,270), .sad:cut(512,991,330,270),
        .angry:cut(908,991,330,270), .love:cut(1309,991,330,270),
        .amazed:cut(1712,991,330,270), .silent:cut(2120,991,330,270)
    ]
    // Flood only the connected background around the outer ink. Preserve
    // whites inside the eyes, bowl, shoes and fingers. Keep effects separate.
    static func cut(_ x:Int,_ y:Int,_ w:Int,_ h:Int)->CGImage {
        let ctx=bitmap(w,h)
        let img=Original.card.cropping(to:CGRect(x:x,y:y,width:w,height:h))!
        ctx.draw(img,in:CGRect(x:0,y:0,width:w,height:h))
        let p=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var marked=[Bool](repeating:false,count:w*h)
        var stack=Array(0..<w)
        for i in 0..<h { stack += [i*w,(i+1)*w-1] }
        stack += Array((h-1)*w..<h*w)
        // The curls close around islands of the card's pink paper. Seed
        // those islands too, well outside the eyebrows, cheeks and hands.
        for row in 0..<(h*3/4) {
            let margin = row < h*46/100 ? w*22/100 : w/6
            for x in 0..<margin {
                stack.append(row*w+x)
                stack.append(row*w+w-1-x)
            }
        }
        while let i=stack.popLast() {
            if i<0 || i>=w*h || marked[i] {continue}
            let b=i*4
            let highCurl=i/w<h*46/100 && (i%w<w*22/100 || i%w>w*78/100)
            if highCurl ? p[b+1]<157 : (p[b+1]<197 || p[b+2]<184) {continue}
            marked[i]=true
            stack += [i-1,i+1,i-w,i+w]
        }
        var keep=[Int]()
        for i in 0..<w*h where !marked[i] {
            var component=[Int]()
            stack=[i]
            while let j=stack.popLast() {
                if j<0 || j>=w*h || marked[j] {continue}
                marked[j]=true;component.append(j)
                stack += [j-1,j+1,j-w,j+w]
            }
            if component.count>keep.count {keep=component}
        }
        for i in keep {marked[i]=false}
        for i in 0..<w*h where marked[i] {
            for channel in 0...3 {p[4*i+channel]=0}
        }
        Original.cleanEdges(ctx)
        return ctx.makeImage()!
    }
}

extension Paint {
    // Draw one articulated region in its original sheet coordinates.
    func part(_ img:CGImage,_ mask:String,_ pivot:P = .zero,_ angle:CGFloat=0,_ shift:P = .zero) {
        at(pivot+shift,angle) {
            at(pivot * -1) {
                c.addPath(outline(mask)); c.clip()
                stamp(img,0,0,1)
            }
        }
    }

    func meal(_ pose:Pose) {
        let img=Card.images[.meal]!
        let t=pose.cycle
        let dip=pow(0.5+0.5*cos(t),1.6)
        let bite=pow(0.5-0.5*cos(t),5)
        oval(160,301,101,8,0x723424,0,0.14)
        at(P(35,19)) {
            part(Curls.draw(img,pose),"M 0 0 L 251 0 L 251 277 L 183 277 L 180 289 L 0 289 Z")
            // Fill the small area behind the spoon with cheek, then bring
            // the actual illustrated hand, handle and spoon up to the mouth.
            path("M 85 142 Q 104 139 110 129 Q 130 121 131 134 L 128 149 L 112 152 L 86 150 Z",0xffe9e0,0)
            path("M 116 131 Q 120 136 125 131",nil,3)
            if bite>0.2 { oval(120,133,4*bite,3*bite,ink) }
            if bite>0.52 || pose.blink {
                for x:CGFloat in [94,141] {
                    oval(x,x==94 ? 117:120,6,8,0xffe9e0)
                    at(P(x,x==94 ? 117:120)) {path("M -5 0 Q 0 5 5 0",nil,3.5)}
                }
            }
            part(img,"M 63 141 L 77 134 L 94 140 L 106 131 L 117 126 L 128 128 L 129 145 L 117 152 L 91 150 L 89 162 L 84 168 L 70 168 L 63 162 Z",P(76,154),0.64*dip-0.09*bite,P(3*bite,0))
            // The bowl's near rim occludes the spoon as she scoops.
            part(img,"M 88 169 Q 116 182 143 168 L 148 198 L 121 203 L 87 193 Z")
        }
    }

    func tablet(_ pose:Pose) {
        let img=Card.images[.tablet]!
        let t=pose.cycle, tap=pow(max(0,sin(t*2)),8)
        let nod=0.021*sin(t)
        oval(160,301,102,8,0x723424,0,0.14)
        at(P(32,38)) {
            let curls=Curls.draw(img,pose)
            // Fill behind the tablet before it rocks away from the hair.
            rect(34,117,46,52,6,0x4b332d,0)
            part(img,"M 0 145 L 256 145 L 256 251 Q 110 266 0 251 Z")
            at(P(126,156),nod) {
                at(P(-126,-156)) {
                    part(curls,"M 0 0 L 256 0 L 256 228 L 188 210 L 159 173 L 135 160 L 39 167 L 0 207 Z")
                    if cos(t-1.6)>0 && !pose.blink {
                        for x:CGFloat in [92,142] {
                            oval(x,124,10,6.5,0xffe8df)
                            oval(x-2+2*sin(t*3),124,4.2,5.4,ink)
                        }
                    }
                }
            }
            // Both palms rotate with the device, the thumb moves on its edge.
            let pivot=P(92,202)
            at(pivot,-0.04*sin(t-0.4),1.05,1.048) {
                at(pivot * -1) {
                    part(img,"M 34 144 Q 33 136 43 135 L 106 137 Q 114 137 117 144 L 126 166 Q 141 165 141 184 L 132 206 L 58 204 L 42 195 L 38 176 L 41 167 Z")
                    part(img,"M 118 169 L 135 169 L 145 183 L 139 200 L 122 198 L 115 183 Z",P(138,191),0.112*tap)
                }
            }
        }
    }

    func expression(_ pose:Pose) {
        let act=pose.action,t=pose.cycle
        let img=Curls.draw(Card.images[act]!,pose)
        let beat=pow(0.5-0.5*cos(t),3)
        var rise:CGFloat=0, tilt:CGFloat=0, sway:CGFloat=0
        switch act {
        case .joy: rise=13*pow(sin(t),4); tilt=0.032*sin(t)
        case .sad: rise=2.2*abs(sin(t*3)); tilt=0.032*sin(t)
        case .angry: sway=3*sin(7*t)*beat; rise=5*beat
        case .love: rise=4*beat
        case .amazed: rise=15*pow(0.5-0.5*cos(t),10);tilt=0.048*beat
        case .silent: tilt = -0.045*beat; rise = -4*beat
        default: break
        }
        oval(160,303,103-rise*0.6,8,0x723424,0,0.16-rise*0.004)
        at(P(160+sway,305-rise),tilt,0.75,0.75) {
            at(P(-165,-264)) {
                stamp(img,0,0,1)
                switch act {
                case .joy:
                    for s:CGFloat in [-1,1] {
                        let a=pow(sin(t),4)
                        at(P(165+s*132,88),0,s,1) {
                            line([P(3,-16),P(13+a*6,-26)],6,0xb37c58,0.45+0.55*a)
                            line([P(8,1),P(22+a*5,0)],5,0xb37c58,0.45+0.55*a)
                        }
                    }
                case .sad:
                    for s:CGFloat in [-1,1] {
                        let f=(pose.phase*2+(s>0 ? 0.43:0)).truncatingRemainder(dividingBy:1)
                        at(P(158+s*(58+7*f),181+53*f)) {
                            path("M 0 -8 Q 12 8 0 8 Q -12 8 0 -8 Z",0xbacedd,1.8,0x8498a8,sin(.pi*f))
                        }
                    }
                case .angry:
                    at(P(293,53),0.13*sin(t*3),0.78+0.34*beat,0.78+0.34*beat) {
                        for i in 0..<4 {
                            at(.zero,CGFloat(i)*CGFloat.pi/2) {path("M 5 21 Q 4 5 21 6",nil,6)}
                        }
                    }
                case .love:
                    for n:CGFloat in [0,0.5] {
                        let f=(pose.phase+n).truncatingRemainder(dividingBy:1)
                        c.saveGState();c.setAlpha(sin(.pi*f))
                        heart(P(287+14*sin(f * .pi),113-89*f),0.74+0.87*f)
                        c.restoreGState()
                    }
                case .amazed:
                    at(P(291,87-8*beat),0.22,0.8+0.27*beat,0.8+0.27*beat) {
                        for x:CGFloat in [-11,11] {
                            line([P(x,-52),P(x,-19)],10)
                            oval(x,0,5.5,6,ink)
                        }
                    }
                case .silent:
                    for i in 0...3 {
                        let f=CGFloat(i)
                        oval(15+f*17,53-4*sin(t-0.8*f),4.6,4.6,ink,0,0.2+0.8*min(1,max(0,(pose.phase*6-f)*2))*min(1,(1-pose.phase)*6))
                    }
                default: break
                }
            }
        }
    }
}
