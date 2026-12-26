import AppKit
import ImageIO

// Sample original PNGs as sprite textures. Nothing is written back to the source files.
enum Original {
    static var base = Bundle.main.resourceURL!.appendingPathComponent("Originals")
    static func sheet(_ name:String) -> CGImage {
        let url=base.appendingPathComponent(name+".png")
        guard let data=CGImageSourceCreateWithURL(url as CFURL,nil),
              let img=CGImageSourceCreateImageAtIndex(data,0,nil) else { fatalError("Missing bundled artwork: \(name)") }
        return img
    }
    // Unmix the pale paper from the antialiased edge of the brown ink.
    // Limit the operation to a narrow band along existing alpha boundaries.
    // Always write premultiplied channels for Core Graphics interpolation.
    static func cleanEdges(_ ctx:CGContext) {
        let w=ctx.width, h=ctx.height, count=w*h
        let p=ctx.data!.assumingMemoryBound(to:UInt8.self)
        let radius=w>800 ? 5:2
        var edge=[Bool](repeating:false,count:count)
        for i in 0..<count where p[4*i+3]==0 {
            if i<w || i>=count-w || i%w==0 || i%w==w-1 {continue}
            if p[4*(i-1)+3]==0 && p[4*(i+1)+3]==0 && p[4*(i-w)+3]==0 && p[4*(i+w)+3]==0 {continue}
            for y in max(0,i/w-radius)...min(h-1,i/w+radius) {
                for x in max(0,i%w-radius)...min(w-1,i%w+radius) {edge[y*w+x]=true}
            }
        }
        for i in 0..<count where edge[i] {
            // The large watercolour portraits contain pale paper texture
            // inside the face and hands. Only treat their outer hair edge.
            if w>800 && i/w>h/4 && i%w>w/5 && i%w<w*4/5 && i/w<h*97/100 {continue}
            let px=p+i*4
            let a=Int(px[3])
            if a==0 {continue}
            let g=Int(px[1])*255/a, r=Int(px[0])*255/a
            // Leave the coral knit and the warm, open sweater hem intact.
            if g<68 || r-g>46 {continue}
            let coverage=min(255,max(0,(211-g)*255/149))
            let alpha=coverage*a/255
            for (j,ink) in [65,41,34].enumerated() {
                let raw=Int(px[j])*255/a
                let tone=(raw*max(0,106-g)+ink*min(38,g-68))/38
                px[j]=UInt8(min(255,tone*alpha/255))
            }
            px[3]=UInt8(alpha)
        }
    }
    static let card=sheet("YanaIP设定卡")
    static let front:CGImage = {
        let frame=card.cropping(to:CGRect(x:145,y:163,width:395,height:610))!
        let c=bitmap(395,610);c.draw(frame,in:CGRect(x:0,y:0,width:395,height:610))
        let b=c.data!.assumingMemoryBound(to:UInt8.self)
        var stack=[0]
        while let j=stack.popLast() {
            if j<0 || j>=395*610 || b[4*j+1]<146 {continue}
            for k in 0..<4 { b[j*4+k]=0 }
            stack += [j+1,j-1,j+395,j-395]
        }
        for y in 425..<610 { for x in 0..<395 where x<80 || x>329 {
            let i=(y*395+x)*4;for k in 0..<4 {b[i+k]=0}
        }}
        for row in 0..<350 { for x in 0..<395 where x<65 || x>330 {
            let i=4*(row*395+x)
            if b[i+1]>170 {for ch in 0...3 {b[i+ch]=0}}
        }}
        cleanEdges(c)
        return c.makeImage()!
    }()
    static let head=texture(card,CGRect(x:145,y:163,width:395,height:380),hair:true)
    static let knit=card.cropping(to:CGRect(x:690,y:430,width:40,height:96))!

    static let desk=texture(sheet("专注工作的可爱女孩"),CGRect(x:45,y:130,width:1190,height:1060))
    static let stills:[Act:CGImage] = [
        .idle:texture(sheet("YanaIP"),CGRect(x:120,y:180,width:1040,height:960)),
        .coffee:texture(card,CGRect(x:2236,y:149,width:267,height:252),cardBG:true),
        .sleep:sheet("Rest").cropping(to:CGRect(x:24,y:694,width:596,height:534))!
    ]
    // The card has a cream paper background. Preserve the light parts inside the
    // contour (e.g. face, knitwear), including the gaps in the hair silhouette.
    static func texture(_ source:CGImage,_ rect:CGRect,hair:Bool=false,cardBG:Bool=false)->CGImage {
        let sprite=source.cropping(to:rect)!
        let w=sprite.width,h=sprite.height
        let ctx=bitmap(w,h)
        ctx.draw(sprite,in:CGRect(x:0,y:0,width:w,height:h))
        let back=bitmap(w,h+20)
        if hair { back.draw(card.cropping(to:CGRect(x:870,y:158,width:w,height:h+20))!,in:CGRect(x:0,y:0,width:w,height:h+20)) }
        let curls=back.data!.assumingMemoryBound(to:UInt8.self)
        let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
        for y in 0..<h {
            for x in 0..<w {
                let i=(y*w+x)*4
                let r=Int(bytes[i]),g=Int(bytes[i+1]),b=Int(bytes[i+2])
                if hair {
                    let px=x+145,py=y+163

                    if py>515 && px>207 && px<488 && py>532-abs(350-px)/9 { bytes[i+3]=0; continue }
                    if px>239 && px<458 && py>244 && py<397 { continue }
                    if py>=397 && abs(px-350) < min(147,50+(py-397)*3/2) {
                        let index = i + max(0,(py-440)*16/100)*w*4
                        for n in 0..<3 { bytes[i+n]=curls[index+n] }
                        if bytes[i+1]>120 {bytes[i+3]=0}
                        continue
                    }
                    if py>=499 && px>205 && px<485 && g>125 {bytes[i+3]=0;continue}
                } else if cardBG {
                    if w==267 {
                        if (x>26 && x<108 && y>86 && y<151) ||
                           (x>40 && x<97 && y>146 && y<174) ||
                           (x>102 && x<162 && y>132 && y<181) ||
                           (x>=95 && x<=207 && y>65 && y<159) ||
                           (((Double(x)-34)/14)*((Double(x)-34)/14)+((Double(y)-137)/21)*((Double(y)-137)/21)<1) { continue }
                        if g<190 || b<185 {continue}
                    } else {
                        if (x>65 && x<247 && y>70 && y<197) || (x>102 && x<202 && y>190 && y<256) {continue}
                        if x>250 && y<60 || x>281 && y<100 { bytes[i+3]=0;continue }
                        if g<198 || b<179 {continue}
                    }
                } else if min(r,g,b)<248 || (w==1090 && y>676 && y<985 && abs(x-531)<272) { continue }
                let amount=cardBG ? 0 : max(0,min(255,(214-g)*3))
                if amount<255 {
                    for ch in 0..<3 {bytes[i+ch]=UInt8(max(0,Int(bytes[i+ch])-(255-amount)))}
                    bytes[i+3]=UInt8(amount)
                }
            }
        }
        for i in stride(from:0,to:w*h*4,by:4) where bytes[i+3]==0 {bytes[i]=0; bytes[i+1]=0; bytes[i+2]=0}
        cleanEdges(ctx)
        return ctx.makeImage()!
    }
}
extension Paint {
    func stamp(_ img:CGImage,_ x:CGFloat,_ y:CGFloat,_ scale:CGFloat) {
        at(P(x,y+scale*CGFloat(img.height)),0,scale,-scale) {
            c.interpolationQuality = .high
            c.draw(img,in:CGRect(x:0,y:0,width:img.width,height:img.height))
        }
    }
    func originalHead(_ closed:Bool,_ hairLayer:CGImage) {
        // Origin of this joint corresponds to (350, 327) on the original sheet.
        stamp(hairLayer,-126.5,-106,0.5)
        if closed {
            for p in [P(-19.5,6.5),P(17.75,4.5)] {
                at(p,-0.05) {
                    oval(0,0,5.5,6.8,0xffe6db)
                    path("M -5 0 Q 0 4.5 5 0",nil,2.6,0x422921)
                }
            }
        }
    }
}
