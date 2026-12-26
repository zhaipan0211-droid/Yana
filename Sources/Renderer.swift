import AppKit
import ImageIO

final class Renderer {
    let stills: [Act:CGImage]
    init() { stills=Original.stills }
    func draw(_ c:CGContext, _ pose:Pose) {
        let a=Paint(c)
        if pose.turn {
            a.oval(160,303,66,6,0x633720,0,0.16)
            a.stamp(Original.front,66,26,0.46)
            return
        }
        switch pose.action {
        case .walk,.run: a.stride(pose)
        case .yoga: a.yoga(pose)
        case .work: a.work(pose)
        case .coffee: a.coffee(pose)
        case .meal: a.meal(pose)
        case .tablet: a.tablet(pose)
        case .joy,.sad,.angry,.love,.amazed,.silent: a.expression(pose)
        case .idle,.sleep:
            let sprite=pose.action == .sleep ? stills[.sleep]! : Curls.draw(stills[pose.action]!,pose)
            let w:CGFloat = pose.action == .sleep ? 258 : 225
            let h=w*CGFloat(sprite.height)/CGFloat(sprite.width)
            a.oval(160,300,105,8,0x723424,0,0.15)
            if pose.action == .sleep {
                let scale=w/CGFloat(sprite.width)
                // Short inhale, slower exhale and a brief relaxed pause.
                let f=pose.phase
                let breath:CGFloat
                if f<0.39 { breath=(1-cos(.pi*f/0.39))*0.5 }
                else if f<0.95 { breath=(1+cos(.pi*(f-0.39)/0.56))*0.5 }
                else { breath=0 }
                a.at(P(160-w/2,312-h),0,scale,scale) {
                    // The pillow and curled legs stay put. Rock the head and
                    // upper sweater around the contact point of cheek and hands.
                    let top=a.outline("M 0 0 L 596 0 L 596 282 L 487 282 L 436 332 L 212 350 L 112 272 L 0 258 Z")
                    a.at(P(421,260),0.054*breath) {
                        a.at(P(-421,-260)) {
                            c.addPath(top);c.clip()
                            a.stamp(sprite,0,0,1)
                        }
                    }
                    // The seam follows the original waistband and bent knee.
                    c.addPath(a.outline("M 0 215 L 119 215 L 161 283 Q 182 310 220 310 L 264 310 Q 301 273 348 266 Q 405 255 462 263 L 485 236 L 596 236 L 596 534 L 0 534 Z"))
                    c.clip()
                    a.stamp(sprite,0,0,1)
                }
            } else {
            a.at(P(160,313),0,1,-1) {
                c.interpolationQuality = .high
                c.draw(sprite,in:CGRect(x:-w/2,y:0,width:w,height:h))
            }
            }
            if pose.blink {
                // Pixel coordinates of the original eyes, scaled by the same
                // transform as the portrait. Only cover the eyes during a blink.
                let scale=w/CGFloat(sprite.width)
                let eyes:[P]
                switch pose.action {
                case .idle: eyes=[P(390,498),P(575,537)]
                default: eyes=[]
                }
                for point in eyes {
                    a.at(P(160-w/2+point.x*scale,313-h+point.y*scale),0.10) {
                        a.oval(0,0,5.4,6.7,0xffe8df)
                        a.path("M -4 0 Q 0 4 4 0",nil,2.6)
                    }
                }
            }
            for n in 0...1 {
                let f=(pose.phase+CGFloat(n)*0.5).truncatingRemainder(dividingBy:1)
                let fade=sin(.pi*f)
                c.saveGState()
                c.setAlpha(fade)
                switch pose.action {
                case .sleep:
                    a.at(P(224+36*f,85-54*f),0.15,0.45+f,0.45+f) {
                        let pts=[P(-7,-6),P(6,-6),P(-6,6),P(7,6)]
                        a.line(pts,6,0xfff3db); a.line(pts,3,cocoa)
                    }
                case .idle: a.oval(265+18*f,151-54*f,3+4*f,3+4*f,0xffe9e0,2)
                default: break
                }
                c.restoreGState()
            }
        }
    }
    func frame(_ pose:Pose, _ size:Int) -> CGImage {
        let c=bitmap(size,size)
        c.translateBy(x:0,y:CGFloat(size))
        c.scaleBy(x:CGFloat(size)/320,y:-CGFloat(size)/320)
        draw(c,pose)
        if stills[pose.action] == nil { grain(c) }
        return c.makeImage()!
    }
}

func bitmap(_ w:Int,_ h:Int)->CGContext {
    CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
              space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
}
// A fixed fine grain keeps the pastel tones from flickering between frames.
private func grain(_ c:CGContext) {
    let p=c.data!.assumingMemoryBound(to:UInt8.self)
    var seed:UInt32=17347
    for i in stride(from:0,to:c.width*c.height*4,by:4) {
        seed = seed &* 1664525 &+ 1013904223
        if p[i+3] != 255 {continue}
        let grain=Int(seed>>28)-7
        for j in i...i+2 { p[j]=UInt8(clamping:Int(p[j])+grain) }
    }
}
