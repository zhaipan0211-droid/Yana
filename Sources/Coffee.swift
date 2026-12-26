import AppKit

// Work in the 267 × 252 coordinates of the coffee vignette. Fill only the
// area hidden by the original raised mug using the visible cheek and curls.
enum Coffee {
    static let original = Original.stills[.coffee]!
    static let portrait:CGImage = {
        let ctx=bitmap(267,252)
        ctx.translateBy(x:0,y:252); ctx.scaleBy(x:1,y:-1)
        let p=Paint(ctx)
        p.at(P(253,0),0,-0.955,1) {
            ctx.addPath(p.outline("M 128 0 L 194 0 L 274 70 L 274 252 L 128 252 Z")); ctx.clip()
            p.stamp(original,0,0,1)
        }
        ctx.addPath(p.outline("M 76 0 L 267 0 L 267 252 L 109 252 L 109 172 L 108 157 L 116 113 L 119 75 L 121 67 L 99 55 L 77 40 Z"))
        ctx.clip(); p.stamp(original,0,0,1)
        return ctx.makeImage()!
    }()
}
struct Sip {
    let lift:CGFloat
    // The cup, fingers and bent straw share a single translation.
    static let mouth=P(125.5,134)
    static let socket=P(82,66)
    let scale:CGFloat=0.73
    let tip:P
    var lid:P { tip+P(-21,35) }
    var bend:P { tip+P(-14,14) }
    let eyesClosed:Bool
    init(_ pose:Pose) {
        let t=pose.phase
        func ramp(_ a:CGFloat,_ b:CGFloat)->CGFloat {
            let u=max(0,min(1,(t-a)/(b-a)))
            return u*u*(3-2*u)
        }
        lift=ramp(0.20,0.41)-ramp(0.64,0.85)
        eyesClosed=(t>0.42 && t<0.63) || pose.blink
        tip=Self.mouth+P(-8,11+cos(pose.cycle))*(1-lift)
    }
    func point(_ v:P)->P {
        lid+(v-Self.socket)*scale
    }
}
extension Paint {
    func coffee(_ pose:Pose) {
        let sip=Sip(pose)
        let hair=Curls.draw(Coffee.portrait,pose)
        let scale:CGFloat=0.84
        let wrist=sip.point(P(29,142))
        let elbow=P(69,228-5*sip.lift)
        at(P(160-133*scale,83),0,scale,scale) {
            stamp(hair,0,0,1)
            if sip.eyesClosed {
                for x:CGFloat in [109,151] {
                    at(P(x,128)) {
                        oval(0,0,6,8,0xffe8df)
                        path("M -5 0 Q 0 5 5 0",nil,2.9)
                    }
                }
            }
            // One continuous knit sleeve, with the cuff attached to the hand.
            let sleeve=CGMutablePath()
            sleeve.move(to:P(89,200))
            sleeve.addQuadCurve(to:elbow,control:P(68,234))
            sleeve.addQuadCurve(to:wrist,control:P(wrist.x-5,elbow.y-6))
            shape(sleeve,nil,43)
            shape(sleeve,nil,35,0xf7aa98)
            c.saveGState()
            c.setLineWidth(34); c.addPath(sleeve); c.replacePathWithStrokedPath(); c.clip()
            for j in 0...1 {stamp(Original.knit,18+CGFloat(j)*44,151,1.1)}
            c.restoreGState()
            at(wrist,-0.44+0.1*sip.lift) {
                path("M -19 -2 Q 0 4 19 -2 L 19 12 Q 0 19 -19 12 Z",0xfba899,3)
                for i in -2...2 {let x=CGFloat(i*6);line([P(x,4),P(x,11)],2.5,0xd78171)}
            }
            at(sip.lid,0,sip.scale,sip.scale) {
                at(Sip.socket * -1) {
                    // Keep the original lid, fingers, sleeve label and shading together.
                    c.addPath(outline("M 27 89 L 28 80 L 35 76 L 36 67 Q 37 59 74 59 Q 110 60 110 69 L 111 76 Q 118 77 116 91 L 111 94 L 98 174 Q 94 183 46 178 L 40 174 L 38 162 Q 17 162 18 137 Q 18 118 32 114 L 30 93 Z"))
                    c.clip()
                    // Back the pale paper at the base where the source has transparent flecks.
                    rect(45,159,50,18,5,0xfff9f1,0)
                    stamp(Coffee.original,0,0,1)
                }
            }
            // The tip rests on the lower lip. Keep the bend below the eyes.
            oval(sip.lid.x,sip.lid.y,5.5,2.4,ink)
            let straw=[sip.lid,sip.bend,sip.tip]
            line(straw,6.1,0x4f3027)
            line(straw,3.1,0xf9ae99)
            // Preserve the original smile in front of the end of the straw.
            c.saveGState()
            c.addEllipse(in:CGRect(x:120,y:130,width:11,height:5.4))
            c.clip()
            stamp(hair,0,0,1)
            c.restoreGState()
            for f:CGFloat in [0.21,0.46,0.71] {
                let p=sip.lid+(sip.bend-sip.lid)*f
                line([p+P(-1,0),p+P(1,1)],1.25,0xffeed4)
            }
        }
    }
}
