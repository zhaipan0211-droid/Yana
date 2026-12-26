import AppKit

// A chain of short pendulums, driven at the step frequency. The phase delay
// increases down the locks. Only the area behind the jaw/shoulders is weighted.
enum Curls {
    static func draw(_ img:CGImage, _ pose:Pose, padding:Int=0) -> CGImage {
        let width=img.width,height=img.height, stride=img.bytesPerRow
        let ctx=bitmap(width+2*padding,height+2*padding)
        let out=ctx.data!.assumingMemoryBound(to:UInt8.self)
        let pixels=img.dataProvider!.data!
        let src=CFDataGetBytePtr(pixels)!
        let rowSize=ctx.bytesPerRow
        let t=Double(pose.cycle)
        let side=pose.action.speed>0
        let fast=pose.action == .run
        let yoga=pose.action == .yoga
        let w=Double(width),h=Double(height)
        // Motion is anchored on the original face. Keep eyes, cup, neck,
        // work surface and hands fixed. Profile art faces left in local space.
        for y in -padding..<(height+padding) {
            let dst=out+(y+padding)*rowSize
            let sourceRow=max(0,min(height-1,y))*stride
            if y>=0 && y<height { memcpy(dst+4*padding,src+sourceRow,width*4) }
            let u=max(0,min(1,(Double(y)/h-0.31)/0.66))
            if u<=0 {continue}
            let weight=u*u*(1.8-0.8*u)
            let lag=1.65*u
            for sign in [-1.0,1.0] {
                if side && sign<0 { continue }
                let offset,rise,root,extent:Double
                if side {
                    let wind=fast ? 0.077:0.014
                    let swing=(fast ? 0.046:0.038)*sin(2*t-lag-0.4)+0.014*sin(t-1.2*lag)
                    offset=w*weight*(wind+swing)
                    rise=h*weight*((fast ? 0.017:0.010)*sin(2*t-lag-1.8)-(fast ? 0.028:0.004))
                    root=0.645;extent=0.855
                } else if yoga {
                    offset=w*weight*(0.092*sin(t-0.24*u)+sign*0.009*sin(2*t-lag))
                    rise=sign*h*weight*0.04*sin(t-0.18*u)
                    root=0.26;extent=0.426
                } else {
                    let amp=pose.action == .love ? 0.024 : (pose.action == .work ? 0.017:0.014)
                    offset=sign*w*amp*weight*sin(t-lag+0.3*sign)
                    rise=0
                    root=0.30;extent=0.464
                }
                let left=side ? Int(w*root) : (sign<0 ? -padding:Int(w*(0.5+root)))
                let right=sign<0 ? Int(w*(0.5-root)):width+padding
                for x in left..<right {
                    let distance=side ? Double(x)/w : abs(Double(x)/w-0.5)
                    let a=min(1,max(0,(distance-root)/(extent-root)))
                    let mix=a*a*(3-2*a)
                    let sx=Double(x)-mix*offset,sy=Double(y)-mix*rise
                    let ix=Int(floor(sx)),iy=Int(floor(sy))
                    let d=dst+4*(x+padding)
                    if ix<0 || ix>=width-1 || iy<0 || iy>=height-1 {
                        d[0]=0;d[1]=0;d[2]=0;d[3]=0;continue
                    }
                    let fx=Int(256*(sx-Double(ix))),fy=Int(256*(sy-Double(iy)))
                    let p=src+iy*stride+ix*4
                    for k in 0..<4 {
                        let v0=Int(p[k])*(256-fx)+Int(p[k+4])*fx
                        let v1=Int(p[k+stride])*(256-fx)+Int(p[k+stride+4])*fx
                        d[k]=UInt8((v0*(256-fy)+v1*fy)>>16)
                    }
                }
            }
        }
        return ctx.makeImage()!
    }
}
