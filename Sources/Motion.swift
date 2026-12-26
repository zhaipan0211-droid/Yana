import AppKit

struct Pose {
    let action:Act
    var time:CGFloat
    var facing:CGFloat = 1
    var phase:CGFloat { (time/action.period).truncatingRemainder(dividingBy:1) }
    var cycle:CGFloat { phase*tau }
    var turn=false
    var closeEyes:Bool? = nil
    var blink:Bool { closeEyes ?? ((time+1.5).truncatingRemainder(dividingBy:3.7) < 0.13) }
}

// In the hip frame. The strap is anchored to the turning shoulder, while
// the satchel hangs from its own brass ring and trails the change of direction.
struct Satchel {
    let shoulder:P
    let ring:P
    let tilt:CGFloat
    init(_ phase:CGFloat) {
        let lean=0.355*sin(phase)
        shoulder=P(-21,-65).applying(CGAffineTransform(rotationAngle:lean))
        let direction=0.585-0.090*sin(phase)-0.081*cos(phase)
        ring=shoulder+P(sin(direction),cos(direction))*64
        tilt=0.20*sin(phase-0.37)-0.052*sin(2*phase-0.6)
    }
}

extension Paint {
    // One knit silhouette. Shoulder, sleeve, underarm and side seam are
    // continuous Bézier curves, with no stroke at the attachment points.
    func sweater(_ bend:CGFloat,_ breath:CGFloat) {
        struct Arm {
            let side:CGFloat
            let tilt:CGFloat
            func pt(_ d:CGFloat,_ h:CGFloat)->P {
                P(side*(26+cos(tilt)*d-sin(tilt)*h),-50+sin(tilt)*d+cos(tilt)*h)
            }
        }
        let arms:[Arm]=[-1,1].map{Arm(side:$0,tilt:0.11+0.22*$0*bend+0.065*breath)}
        let l=arms[0], r=arms[1]
        for a in arms {
            at(a.pt(65,0),a.side*a.tilt,a.side,1) {
                path("M -5 -10 Q 4 -13 9 -9 Q 16 -9 17 -3 Q 23 2 15 7 Q 9 12 -4 10 Z",skin,3.6)
            }
        }
        path("M -10 -80 L -10 -62 Q 0 -55 10 -62 L 10 -80",skin,3.8)
        let body=CGMutablePath()
        body.move(to:P(-12,-68))
        body.addCurve(to:l.pt(21,-15),control1:P(-23,-68),control2:l.pt(7,-16))
        body.addCurve(to:l.pt(65,-14),control1:l.pt(35,-15),control2:l.pt(52,-18))
        body.addQuadCurve(to:l.pt(65,14),control:l.pt(68,0))
        body.addCurve(to:l.pt(22,15),control1:l.pt(52,18),control2:l.pt(34,16))
        body.addCurve(to:P(-33,-28),control1:l.pt(11,15),control2:P(-32,-36))
        let level = -0.355*bend
        let hips=CGAffineTransform(rotationAngle:level)
        body.addQuadCurve(to:P(-38,3).applying(hips),control:P(-40,-12).applying(hips))
        body.addQuadCurve(to:P(38,3).applying(hips),control:P(0,8).applying(hips))
        body.addQuadCurve(to:P(33,-28),control:P(40,-12).applying(hips))
        body.addCurve(to:r.pt(22,15),control1:P(32,-36),control2:r.pt(11,15))
        body.addCurve(to:r.pt(65,14),control1:r.pt(34,16),control2:r.pt(52,18))
        body.addQuadCurve(to:r.pt(65,-14),control:r.pt(68,0))
        body.addCurve(to:r.pt(21,-15),control1:r.pt(52,-18),control2:r.pt(35,-15))
        body.addCurve(to:P(12,-68),control1:r.pt(7,-16),control2:P(23,-68))
        body.addQuadCurve(to:P(-12,-68),control:P(0,-58))
        body.closeSubpath()
        c.saveGState()
        c.addPath(body);c.clip()
        c.setFillColor(color(0xf7aa98));c.fill(CGRect(x:-130,y:-110,width:260,height:150))
        // The knit is sampled from the pink part of the original sleeve only.
        for i in -3...3 {
            at(P(CGFloat(i)*36,-72)) {stamp(Original.knit,-18,0,0.9)}
        }
        for a in arms {
            at(a.pt(0,0),a.side*a.tilt,a.side,1) {
                c.addPath(outline("M 0 -22 L 73 -21 L 74 20 L 18 20 Q 2 8 0 -22 Z"));c.clip()
                at(P(0,0),-.pi/2) {stamp(Original.knit,-18,-3,0.9)}
                path("M 54 -17 L 68 -17 L 68 17 L 54 17 Z",0xf7a18f,0)
                for y:CGFloat in [-10,-5,0,5,10] {line([P(58,y),P(65,y)],2,0xd57b6a,0.72)}
                path("M 55 -16 Q 53 0 55 16",nil,2,0xca6c62)
            }
        }
        at(.zero,level) {
        path("M -39 -9 Q 0 -5 39 -9 L 39 10 L -39 10 Z",0xf59e8e,0)
        for i in -6...6 { let x=CGFloat(i*6);line([P(x,-5),P(x,3)],2.3,0xd47e69) }
        }
        path("M -22 -70 Q -3 -47 22 -70 L 12 -73 L -18 -73 Z",0xed9280,2,0xb86150)
        c.restoreGState()
        shape(body,nil,3.8)
    }
    func frontBag(_ bag:Satchel) {
        let strap=CGMutablePath()
        strap.move(to:bag.shoulder)
        let d=bag.ring-bag.shoulder
        strap.addQuadCurve(to:bag.ring,control:bag.shoulder+d*0.5+P(-d.y,d.x)*0.092)
        shape(strap,nil,7.6)
        shape(strap,nil,4.2,0xe8b888)
        // Trace the bag from the character sheet, including the clasp and the
        // ring. Rotate the artwork about that ring, not the middle of the bag.
        at(bag.ring,bag.tilt,0.46,0.46) {
            at(P(-237,-354)) {
                c.addPath(outline("M 228 353 Q 229 345 239 343 L 291 334 Q 306 331 311 364 L 309 369 L 318 396 Q 319 409 279 415 Q 240 421 236 409 Q 230 400 228 353 Z"))
                c.clip()
                stamp(Original.front,0,0,1)
            }
        }
    }
    func yoga(_ pose:Pose) {
        // Standing lateral stretch. Both legs and shoes are one unmodified
        // region of the original front view. Only the upper body pivots.
        let t=pose.cycle
        let lean=0.355*sin(t)
        let curls=Curls.draw(Original.head,pose,padding:48)
        oval(160,304,130,9,0x674035,0,0.15)
        path("M 36 277 Q 37 274 45 274 L 275 274 Q 283 274 284 278 L 303 302 Q 306 309 291 309 L 28 309 Q 15 309 17 302 Z",0xd7b7d7,3,0x734859)
        line([P(32,303),P(286,303)],2.8,0xfbe4e4)
        at(P(160,200)) {
            at(.zero,lean) {at(P(0,-110),-lean*0.32){originalHead(true,curls)}}
            c.saveGState()
            c.addPath(outline("M -38 -2 L 38 -2 L 45 25 L 52 36 L 52 104 L -52 104 L -52 36 L -44 25 Z"))
            c.clip()
            stamp(Original.front,-94.3,-177.56,0.46)
            c.restoreGState()
            // The original bag covered this patch of shorts. Reuse the
            // opposite half underneath so moving it never reveals a second bag.
            at(.zero,0,-1,1) {
                c.clip(to:CGRect(x:-38,y:-2,width:29,height:18))
                stamp(Original.front,-94.3,-177.56,0.46)
            }
            at(.zero,lean) { sweater(sin(t),cos(2*t)) }
            frontBag(Satchel(t))
            // Head and torso share the same neck point.
            at(.zero,lean) {
                at(P(0,-110),-lean*0.32) {
                    c.addPath(outline("M -115 -86 L 115 -86 L 115 28 L 70 30 Q 0 42 -68 30 L -115 30 Z"))
                    c.clip(); originalHead(true,curls)
                }
            }
        }
    }
    func work(_ pose:Pose) {
        let t=pose.cycle
        let desk=Curls.draw(Original.desk,pose)
        let typing=cos(t)<0.76
        let tap=typing ? (1+sin(11*t))*0.5 : 0
        oval(160,302,126,8,0x633720,0,0.16)
        // All three planes are viewports onto the same original drawing.
        at(P(15,30),0,0.231,0.231) {
            func plane(_ contour:String, _ dy:CGFloat=0) {
                at(P(0,dy)) {
                    c.addPath(outline(contour)); c.clip()
                    stamp(desk,45,130,1)
                }
            }
            at(P(625,872),0.022*sin(t*2)) {
                at(P(-625,-872-5*cos(t*2))) {
                    plane("M 0 0 L 1250 0 L 1250 1250 L 929 1250 L 850 1112 L 253 1110 L 240 1250 L 0 1250 Z")
                    if pose.blink {
                        for point in [P(508,756),P(703,772)] {
                            at(point,0.08) {
                                oval(0,0,28,31,0xffede6)
                                path("M -22 0 Q 0 20 22 0",nil,12)
                            }
                        }
                    }
                }
            }
            // Back of the cardigan, typing hand and stationary computer.
            plane("M 606 918 L 750 888 Q 898 929 922 1111 L 903 1169 L 605 1176 Z")
            plane("M 619 1053 Q 688 1003 764 1006 L 815 1086 L 805 1141 L 634 1142 Z",-tap*25)
            plane("M 220 889 L 558 889 Q 622 887 635 968 L 682 1136 L 782 1146 L 780 1200 L 270 1200 Z")
            if typing {
                for s:CGFloat in [0,1] {
                    line([P(934+s*34,990+s*35),P(968+s*40,943+s*62)],14,0xffc181,0.22+tap*0.78)
                }
            }
        }
    }
}
