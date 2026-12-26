import AppKit

enum Act: String, CaseIterable {
    case walk = "散步", run = "跑步", yoga = "瑜伽", work = "办公"
    case idle = "发呆", coffee = "喝咖啡", sleep = "午休", love = "比心"
    case meal = "吃饭", tablet = "看 iPad"
    case joy = "开心", sad = "伤心", angry = "生气", amazed = "惊讶", silent = "无语"

    static let groups:[[Act]] = [
        [.meal,.tablet,.coffee],
        [.walk,.run,.yoga,.work,.idle,.sleep],
        [.joy,.sad,.angry,.love,.amazed,.silent]
    ]
    static let titles=["日常","桌面","表情包"]
    var symbol: String {
        switch self {
        case .walk: return "figure.walk"
        case .run: return "figure.run"
        case .yoga: return "figure.yoga"
        case .work: return "laptopcomputer"
        case .idle: return "cloud"
        case .coffee: return "cup.and.saucer"
        case .sleep: return "moon.zzz"
        case .love: return "heart"
        case .meal: return "fork.knife"
        case .tablet: return "ipad"
        case .joy: return "face.smiling"
        case .sad: return "drop"
        case .angry: return "flame"
        case .amazed: return "exclamationmark.2"
        case .silent: return "ellipsis"
        }
    }
    // Keep each stride the same length as the cadence changes.
    private static let walkStride: CGFloat = 104 * 34.0 / 30.0
    var speed: CGFloat { self == .walk ? Self.walkStride / period : (self == .run ? 223 : 0) }
    var frameRate:CGFloat {
        switch self {
        case .walk,.run,.coffee,.meal,.tablet,.yoga,.joy,.angry,.amazed: return 30
        case .work: return 20
        default: return 12
        }
    }
    var period: CGFloat {
        switch self {
        case .walk: return 1.4
        case .run: return 0.7333333333
        case .yoga: return 8
        case .work: return 4
        case .sleep: return 4.8
        case .coffee: return 6
        case .tablet: return 5
        case .meal: return 4
        case .joy: return 2
        case .angry: return 2.4
        default: return 3
        }
    }
}
typealias P = CGPoint
extension CGPoint {
    init(_ x: CGFloat, _ y: CGFloat) { self.init(x:x,y:y) }
    static func +(a:P,b:P) -> P { P(a.x+b.x,a.y+b.y) }
    static func -(a:P,b:P) -> P { P(a.x-b.x,a.y-b.y) }
    static func *(a:P,b:CGFloat) -> P { P(a.x*b,a.y*b) }
    var length: CGFloat { hypot(x,y) }
}
let tau = CGFloat.pi * 2
let ink = 0x39231d, hair = 0x503933, pink = 0xf79484, light = 0xffb5a2
let skin = 0xffe5da, cocoa = 0x593a32, rose = 0xbb5f55
func color(_ n:Int, _ a:CGFloat = 1) -> CGColor {
    CGColor(srgbRed:CGFloat(n >> 16)/255,green:CGFloat((n >> 8)&255)/255,blue:CGFloat(n&255)/255,alpha:a)
}

// Local coordinates are in points, positive y down. Each outline is drawn at its joint.
final class Paint {
    let c: CGContext
    init(_ c:CGContext) {
        self.c = c
        c.setLineJoin(.round); c.setLineCap(.round)
    }
    func at(_ p:P,_ angle:CGFloat=0,_ sx:CGFloat=1,_ sy:CGFloat=1,_ draw:()->Void) {
        c.saveGState(); c.translateBy(x:p.x,y:p.y); c.rotate(by:angle)
        c.scaleBy(x:sx,y:sy); draw(); c.restoreGState()
    }
    func shape(_ path:CGPath,_ fill:Int?,_ width:CGFloat,_ stroke:Int=ink,_ alpha:CGFloat=1) {
        if let f=fill { c.setFillColor(color(f,alpha)); c.addPath(path); c.fillPath() }
        if width>0 { c.setLineWidth(width); c.setStrokeColor(color(stroke,alpha)); c.addPath(path); c.strokePath() }
    }
    func oval(_ x:CGFloat,_ y:CGFloat,_ rx:CGFloat,_ ry:CGFloat,_ f:Int,_ w:CGFloat=0,_ a:CGFloat=1) {
        shape(CGPath(ellipseIn:CGRect(x:x-rx,y:y-ry,width:2*rx,height:2*ry),transform:nil),f,w,ink,a)
    }
    func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat,_ f:Int,_ stroke:CGFloat=3.5) {
        shape(CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil),f,stroke)
    }
    func line(_ pts:[P],_ w:CGFloat,_ col:Int=ink,_ alpha:CGFloat=1) {
        let path=CGMutablePath(); path.addLines(between:pts); shape(path,nil,w,col,alpha)
    }
    static var paths:[String:CGPath] = [:]
    func path(_ str:String,_ f:Int?=nil,_ w:CGFloat=4,_ stroke:Int=ink,_ alpha:CGFloat=1) {
        shape(outline(str),f,w,stroke,alpha)
    }
    func outline(_ str:String) -> CGPath {
        if let saved=Self.paths[str] { return saved }
        let p=CGMutablePath()
        var tokens=str.split(separator:" ").makeIterator()
        func point()->P { P(CGFloat(Double(tokens.next()!)!),CGFloat(Double(tokens.next()!)!)) }
        while let op=tokens.next() {
            switch op {
            case "M": p.move(to:point())
            case "L": p.addLine(to:point())
            case "C": let a=point(),b=point(); p.addCurve(to:point(),control1:a,control2:b)
            case "Q": let a=point(); p.addQuadCurve(to:point(),control:a)
            case "Z": p.closeSubpath()
            default: preconditionFailure("Unknown drawing command")
            }
        }
        Self.paths[str]=p
        return p
    }
    func heart(_ p:P,_ scale:CGFloat,_ col:Int=0xf68389) {
        at(p,-0.12,scale,scale) {
            path("M 0 10 C -25 -4 -7 -16 0 -6 C 9 -17 24 -4 0 10 Z",col,2.6,0x8d463e)
        }
    }
}
