import AppKit

// All coordinates here are measured in the original profile illustration,
// starting at (552,150). Keep the artwork rigid and pivot at real joints.
enum Profile {
    static let art = Original.card.cropping(to:CGRect(x:552,y:150,width:360,height:640))!
    static let scale:CGFloat=0.456
    // Original ribbing, excluding the ink at the cuff and the sneaker tongue.
    static let ribbing=art.cropping(to:CGRect(x:137,y:522,width:54,height:20))!
    static let upper:CGImage = {
        let src=art.cropping(to:CGRect(x:0,y:0,width:360,height:414))!
        let ctx=bitmap(360,414)
        ctx.draw(src,in:CGRect(x:0,y:0,width:360,height:414))
        let b=ctx.data!.assumingMemoryBound(to:UInt8.self)
        // Exterior flood only. The face is enclosed by the artist's brown outline.
        var seen=Set<Int>(), stack=Array(0..<360)
        stack += [114*360+36,246*360+317,261*360+60]
        while let j=stack.popLast() {
            if j<0 || j>=360*414 || !seen.insert(j).inserted { continue }
            let i=j*4
            guard b[i+1]>139 else {continue}
            b[i]=0;b[i+1]=0;b[i+2]=0;b[i+3]=0
            stack += [j-1,j+1,j-360,j+360]
        }
        for y in 0..<414 {
            for x in 0..<360 {
                let i=4*(y*360+x)
                if y>302 && x>187 && x<242 && x<195+(y-302)*4/5 {
                    // Cover the old side strap and satchel where the curls
                    // continue behind the moving bag.
                    let source=(y*360+min(285,x+49))*4
                    for ch in 0..<4 { b[i+ch]=b[source+ch] }
                }
                if x>82 && x<214 && y>393 {
                    b[i]=0;b[i+1]=0;b[i+2]=0;b[i+3]=0;continue
                }
                if ((x<51 && y>67 && y<155) || (x>279 && y>170 && y<302) || (x<69 && y>240 && y<300)) && b[i+1]>130 {
                    b[i]=0;b[i+1]=0;b[i+2]=0;b[i+3]=0
                }
            }
        }
        Original.cleanEdges(ctx)
        return ctx.makeImage()!
    }()
}

struct Foot {
    let ankle:P
    let angle:CGFloat
    let knee:P
    let hip:P
    let planted:Bool
    // The top of the sock is perpendicular to the shin. The foot rotates
    // independently below it, including while the sole is flat on the ground.
    var shinAngle:CGFloat {atan2(knee.x-ankle.x,ankle.y-knee.y)}
    var shinFrame:CGAffineTransform {
        CGAffineTransform(translationX:ankle.x,y:ankle.y).rotated(by:shinAngle)
    }
    // Measured on the profile sole. During support the shoe rocks about
    // the heel first, then rolls over the ball of the foot before lift-off.
    static let heel=P(44,63),toe=P(-61,63)
    var pivot:P {angle>0 ? Self.heel:Self.toe}
    var contact:P {ankle+pivot.applying(CGAffineTransform(rotationAngle:angle))}
}
struct Step {
    let phase:CGFloat
    let running:Bool
    let duty:CGFloat
    let distance:CGFloat
    let height:CGFloat
    let sway:CGFloat
    let bounce:CGFloat
    init(_ pose:Pose) {
        phase=pose.phase
        running=pose.action == .run
        duty=running ? 0.355:0.594
        distance=pose.action.speed*pose.action.period/Profile.scale
        let beat=phase*tau
        sway=cos(beat-(running ? 0.30:0.14))
        // Load as the trailing toes leave the ground, rise over the support foot.
        bounce=cos(2*beat-(running ? 1.75:0.65))
        height=running ? 415+17*bounce : 420-4.4*bounce
    }
    private func ease(_ x:CGFloat) -> CGFloat {
        let u=min(1,max(0,x))
        return u*u*(3-2*u)
    }
    func walkingAnkle(_ t:CGFloat) -> (P,CGFloat) {
        let origin=5-distance*duty/2
        let heelAngle:CGFloat=0.061, toeAngle:CGFloat = -0.084
        func roll(_ a:CGFloat)->P {
            let p=a>0 ? Foot.heel:Foot.toe
            return p-p.applying(CGAffineTransform(rotationAngle:a))
        }
        if t<=duty {
            // Land softly and bear weight across the sole. Wait until the
            // opposite foot takes the load before rolling off the back heel.
            let a=heelAngle*(1-ease(t/0.044))+toeAngle*ease((t-0.544)/(duty-0.544))
            return (P(origin+t*distance,550-height)+roll(a),a)
        }
        // The ankle passes the planted calf with a relaxed toe. Match the
        // horizontal velocity at both ends so the foot slows before landing.
        let u=(t-duty)/(1-duty)
        let start=roll(toeAngle), end=roll(heelAngle)
        let dx=origin+distance*t+start.x+(end.x-start.x-distance)*ease(u)
        // Fold the knee early, letting the heel follow only after lift-off.
        // The ankle levels during the second half and eases into contact.
        let lift=sin(.pi*(u+0.075*sin(.pi*u)))
        let trail=sin(.pi*min(1,u/0.56))
        let a=toeAngle+(heelAngle-toeAngle)*ease((u-0.16)/0.68)-0.097*trail*trail
        let dy=start.y+(end.y-start.y)*ease(u)-lift*lift*23
        return (P(dx,550-height+dy),a)
    }
    func foot(near:Bool)->Foot {
        let t=(phase+(near ? 0:0.5)).truncatingRemainder(dividingBy:1)
        let advance=distance*duty
        let offset:CGFloat=9
        let origin=offset-advance*0.5
        let hip=P(near ? 4:-4,0)
        let x,y,angle:CGFloat
        if !running {
            let (ankle,a)=walkingAnkle(t)
            let axis=ankle-hip
            // Bend toward the nose. Ease into extension instead of snapping
            // the knee straight when the leg reaches the end of its travel.
            let reach=axis.length
            let flex=6+max(0,139-reach)*0.82
            let knee=hip+axis*0.49+P(-axis.y,axis.x)*(flex/reach)
            return Foot(ankle:ankle,angle:a,knee:knee,hip:hip,planted:t<=duty)
        }
        if t<=duty {
            let u=t/duty
            // Keep the contact patch fixed, including the toe-off roll.
            let rise=pow(max(0,(u-0.74)/0.26),2)
            angle = -rise*0.38
            let pivot=Foot.toe
            x=origin+t*distance+pivot.x*(1-cos(angle))+pivot.y*sin(angle)
            y=550-height+pivot.y*(1-cos(angle))-pivot.x*sin(angle)
        } else {
            let u=(t-duty)/(1-duty)
            let roll:CGFloat=0.38
            let x0=origin+advance+Foot.toe.x*(1-cos(roll))-Foot.toe.y*sin(roll)
            let y0=Foot.toe.y*(1-cos(roll))+Foot.toe.x*sin(roll)
            let lift=sin(.pi*u)
            let follow=sin(tau*u)
            let smooth=u*u*(3-2*u)
            x=x0+(origin-x0)*smooth+follow*34
            y=550-height+y0*(1-u)-lift*68*(1.08-0.48*u)
            angle = -roll*(1-u) - lift*0.67 - follow*0.27
        }
        let ankle=P(x,y)
        // Blend the running knee towards the heel as the leg folds back.
        let shin=ankle+P(-7*cos(angle)+62*sin(angle),-7*sin(angle)-62*cos(angle))
        let half=(hip+ankle)*0.5
        let knee=P(0.38*shin.x + 0.62*half.x - 16,shin.y)
        return Foot(ankle:ankle,angle:angle,knee:knee,hip:hip,planted:t<=duty)
    }
}
extension Paint {
    func sock(_ foot:Foot,_ near:Bool) {
        // Work in the shoe frame. Use the shin for the upper edge and the
        // shoe opening for the bottom edge, with soft folds between the two.
        let bend=foot.shinAngle-foot.angle
        let rotation=CGAffineTransform(rotationAngle:bend)
        func shin(_ x:CGFloat,_ y:CGFloat)->P { P(x,y).applying(rotation) }
        let fabric=CGMutablePath()
        fabric.move(to:shin(-34,-39))
        fabric.addQuadCurve(to:shin(34,-39),control:shin(0,-31))
        fabric.addCurve(to:shin(37,-17),control1:shin(41,-41),control2:shin(42,-27))
        fabric.addCurve(to:P(45,13),control1:shin(39,-9),control2:P(53,-5))
        fabric.addLine(to:P(39,25))
        fabric.addLine(to:P(-30,7))
        fabric.addCurve(to:shin(-36,-17),control1:P(-30,-5),control2:shin(-34,-10))
        fabric.addQuadCurve(to:shin(-34,-39),control:shin(-42,-35))
        fabric.closeSubpath()
        shape(fabric,0xf4bbbc,0)
        c.saveGState()
        c.addPath(fabric);c.clip()
        at(.zero,bend) {
            stamp(Profile.ribbing,-41,-40,1.54)
            for x:CGFloat in [-23,-7,10,26] {
                line([P(x,-13),P(x+1,-6)],3,0xd88a8a,0.32)
            }
        }
        if !near {shape(fabric,0x653937,0,ink,0.13)}
        c.restoreGState()
        shape(fabric,nil,5.8)
    }
    func lowerLeg(_ foot:Foot,_ near:Bool) {
        at(foot.ankle,foot.angle) {
            sock(foot,near)
            // Original shoe silhouette and tongue overlap the foot of the sock.
            c.addPath(outline("M -35 -4 Q -33 -10 -20 -6 Q -6 -3 -3 7 Q 22 22 46 8 Q 55 18 54 56 Q 53 65 18 64 Q -50 74 -76 56 Q -82 25 -53 9 Q -46 1 -40 1 Z"))
            c.clip()
            stamp(Profile.art,-162,-550,1)
            if !near { c.setFillColor(color(0x653937,0.13)); c.fill(CGRect(x:-82,y:-10,width:142,height:82)) }
        }
    }
    func profileLeg(_ foot:Foot,_ near:Bool) {
        let d=foot.knee-foot.hip
        let angle=atan2(-d.x,d.y)
        // A continuous calf contour ends *inside* the original sock artwork.
        // Follow the cuff at the ankle, with a smooth bend at the knee.
        let cuff=foot.shinFrame
        let l=P(-30,-30).applying(cuff),r=P(30,-30).applying(cuff)
        let leg=CGMutablePath()
        let axis=P(cos(angle),sin(angle))
        let calf=foot.ankle-foot.knee
        let tangent=calf*(1/calf.length)
        let shin=near ? 0xffe6dd:0xf8d9cf
        leg.move(to:foot.hip-axis*31)
        leg.addCurve(to:l,control1:foot.knee-P(34,4),control2:l-tangent*15)
        leg.addLine(to:r)
        leg.addCurve(to:foot.hip+axis*31,control1:r-tangent*15,control2:foot.knee+P(34,-4))
        leg.closeSubpath()
        shape(leg,shin,5.9)
        lowerLeg(foot,near)
        at(foot.hip,angle) {
            path("M -40 -17 L 37 -17 L 40 38 Q 12 46 -39 39 Z",near ? 0x56372c:0x412820,6)
            line([P(-30,0),P(-30,32)],4,0x795144)
        }

    }
    func profileArm(_ step:Step,near:Bool) {
        let fast=step.running
        let swing=step.sway*(near ? 1:-1)
        let angle:CGFloat = fast ? -0.34-0.76*swing : -0.115-0.34*swing
        let bend:CGFloat = fast ? 1.19+0.17*swing : 0.24-0.105*swing+0.045*sin(step.phase*tau*2-0.6)
        let elbow=P(0,63)
        at(P(near ? 157:132,near ? 297:290),angle) {
            let end=elbow+P(-sin(bend),cos(bend))*54
            line([.zero,elbow,end],69,ink)
            line([.zero,elbow,end],59,near ? 0xf9aa9c:0xe68c7c)
            if near {
                c.saveGState();c.addEllipse(in:CGRect(x:-29,y:-28,width:58,height:60));c.addRect(CGRect(x:-29,y:0,width:58,height:65));c.clip()
                stamp(Original.knit,-31,-33,1.55);c.restoreGState()
            }
            for d:CGFloat in [10,43] {
                if !near { at(P(0,d)) { path("M -24 1 Q 0 -5 24 0",nil,11,0xd87767) } }
            }
            at(elbow,bend) {
                path("M -24 13 Q -4 18 24 13",nil,12,0xf09281)
                path("M -23 54 Q -30 81 -16 81 Q -10 90 -3 85 Q 3 93 10 85 Q 29 83 22 52 Z",skin,6)
                path("M -29 33 Q 0 39 29 33 L 29 60 Q 0 65 -29 60 Z",0xf8a698,5)
                for i in -2...2 { let x=CGFloat(i*10);line([P(x,41),P(x,55)],4,0xe78a7c) }
            }

        }
    }
    func profileSweater() {
        // Recreate just the panel hidden behind the resting hand and bag.
        let shapePath=outline("M 114 264 Q 139 267 159 248 Q 192 272 204 331 L 222 390 Q 211 408 85 401 L 81 393 L 84 382 Q 74 373 88 346 Q 101 276 114 264 Z")
        c.saveGState()
        c.addPath(shapePath); c.clip()
        for i in 0...2 {
            stamp(Original.knit,CGFloat(78+i*54),265,1.45)
        }
        path("M 80 373 Q 120 383 221 366 L 226 412 L 73 411 Z",0xfaab9c,0)
        for i in 0...14 { let x=CGFloat(87+i*9); line([P(x,382),P(x-1,401)],4,0xe58978) }
        c.clip(to:CGRect(x:90,y:244,width:96,height:38))
        stamp(Profile.upper,0,0,1)
        c.restoreGState()
        shape(shapePath,nil,5.8)
    }
    func profileBag(_ pose:Pose) {
        let t=pose.cycle, fast=pose.action == .run
        let trail=cos(t-0.66)
        let shift=trail*(fast ? 13:8)
        let dy=(fast ? 5.5:3.4)*sin(2*t-1.1)
        let tilt = -trail*(fast ? 0.14:0.079)
        let pivot=P(172+shift,378+dy)
        let xf=CGAffineTransform(translationX:pivot.x,y:pivot.y).rotated(by:tilt)
        let strap=CGMutablePath()
        strap.move(to:P(108,284))
        strap.addQuadCurve(to:P(-52,-15).applying(xf),control:P(91,306)+P(shift*0.5,0))
        strap.move(to:P(179,286))
        strap.addLine(to:P(45,-26).applying(xf))
        shape(strap,nil,13)
        shape(strap,nil,6.8,0xe8b888)
        at(pivot,tilt) {
            path("M -57 -15 L 49 -30 Q 57 -30 59 -16 L 66 34 Q 63 50 -48 50 Q -55 49 -57 38 Z",0xe5ae84,6)
            path("M -57 -15 L 47 -30 Q 56 -30 57 -20 Q 60 9 42 11 L -36 23 Q -55 20 -57 -15 Z",0xf2c192,5)
            heart(P(0,17),1.12,0x91573d)
        }
    }
    func stride(_ pose:Pose) {
        let st=Step(pose), fast=st.running
        let lean:CGFloat=fast ? -0.15:-0.028
        let tilt=lean+(fast ? 0.018:0.007)*sin(2*pose.cycle-0.4)
        oval(160,303,fast ? 64+11*st.bounce:68,6,0x633720,0,fast ? 0.13+0.05*st.bounce:0.16)
        at(P(160+(fast ? -9 : 9)*pose.facing,302+(st.height-615)*Profile.scale),0,-pose.facing*Profile.scale,Profile.scale) {
            at(.zero,tilt) {
                at(P(-150,-418)) {
                    stamp(Curls.draw(Profile.upper,pose,padding:48),-48,-48,1)
                    if pose.blink {
                        oval(87,175,7.6,12.2,0xffe6dc)
                        path("M 80 175 Q 87 181 94 175",nil,5)
                    }
                    profileArm(st,near:false)
                }
            }
            profileLeg(st.foot(near:false),false)
            rect(-55,-31,112,72,20,0x4b2e25,5)
            profileLeg(st.foot(near:true),true)
            at(.zero,tilt) {
                at(P(-150,-418)) {
                    profileSweater()
                    profileBag(pose)
                    profileArm(st,near:true)
                }
            }
        }
    }
}
