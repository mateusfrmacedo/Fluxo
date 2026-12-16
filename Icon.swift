import AppKit

let image = NSImage(size: NSSize(width:1024,height:1024))
image.lockFocus()
func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16)/255, green: CGFloat(hex >> 8 & 255)/255, blue: CGFloat(hex & 255)/255, alpha:1)
}
func panel(_ x: CGFloat,_ y: CGFloat,_ w: CGFloat,_ h: CGFloat,_ radius: CGFloat,_ palette: [Int]) -> NSBezierPath {
    let path = NSBezierPath(roundedRect: NSRect(x:x,y:y,width:w,height:h), xRadius:radius,yRadius:radius)
    NSGradient(colors:palette.map(color))!.draw(in:path,angle:-90)
    return path
}
func shadow(_ blur: CGFloat,_ offset: CGFloat,_ tint: NSColor, draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowBlurRadius = blur
    s.shadowOffset = NSSize(width:0,height:offset)
    s.shadowColor = tint
    s.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}
func gradient(_ colors:[Int]) -> NSGradient {
    NSGradient(colors:colors.map(color))!
}
let tile = panel(72,72,880,880,195,[0xcb9368,0x733d24,0x37190f])
NSGraphicsContext.saveGraphicsState()
tile.addClip()
func glow(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ tint:Int,_ alpha:CGFloat) {
    let c = color(tint)
    NSGradient(colors:[c.withAlphaComponent(alpha),c.withAlphaComponent(0)])!.draw(
        fromCenter:.init(x:x,y:y),radius:0,toCenter:.init(x:x,y:y),radius:r,options:[])
}
func star(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat) {
    shadow(r*0.42,0,.white) {
        let path = NSBezierPath()
        path.move(to:.init(x:x,y:y+r))
        for i in 0..<4 {
            let a = CGFloat(i) * .pi/2
            func point(_ dx:CGFloat,_ dy:CGFloat) -> NSPoint {
                .init(x:x+r*(cos(a)*dx-sin(a)*dy),y:y+r*(sin(a)*dx+cos(a)*dy))
            }
            path.curve(to:point(-1,0),controlPoint1:point(-0.19,0.2),controlPoint2:point(-0.2,0.19))
        }
        path.close()
        path.lineJoinStyle = .round
        path.lineWidth = r*0.105
        NSColor.white.set()
        path.fill()
        path.stroke()
    }
}
// Walnut cabinet and recessed picture tube.
_ = panel(80,92,864,852,187,[0xab6b42,0x81432a,0x62341f])
for i in 0..<160 {
    let grain = NSBezierPath()
    let y = CGFloat(i)*5.4+83
    grain.move(to:.init(x:70,y:y))
    grain.curve(to:.init(x:960,y:y+8),controlPoint1:.init(x:440,y:y+15*sin(y/36)),controlPoint2:.init(x:630,y:y-22*cos(y/53)))
    color(i%2 == 0 ? 0x391604 : 0xffcd88).withAlphaComponent(0.09).setStroke()
    grain.lineWidth = CGFloat(1+i%3)
    grain.stroke()
}
_ = panel(119,169,620,693,120,[0x421d12,0xe6ae76])
_ = panel(128,180,602,670,113,[0x242023,0x514845,0x221f22])
let tube = NSBezierPath(roundedRect:.init(x:158,y:213,width:542,height:606),xRadius:133,yRadius:138)
NSGraphicsContext.saveGraphicsState()
tube.addClip()
let bars = [0xeeeeeb,0xffdb29,0x24dddf,0x4bd36b,0xe552c7,0xfa4843,0x395ee6]
for (i,tint) in bars.enumerated() {
    color(tint).setFill()
    NSRect(x:158+CGFloat(i)*78,y:213,width:79,height:606).fill()
}
NSGradient(colors:[NSColor.black.withAlphaComponent(0.42),.clear,NSColor.black.withAlphaComponent(0.46)])!.draw(in:tube,angle:-90)
for y in stride(from:213,to:820,by:12) {
    NSColor.black.withAlphaComponent(0.15).setFill()
    NSRect(x:158,y:y,width:542,height:4).fill()
}
let shine = NSBezierPath(ovalIn:.init(x:110,y:635,width:650,height:265))
NSGradient(colors:[NSColor.white.withAlphaComponent(0.55),NSColor.white.withAlphaComponent(0.03)])!.draw(in:shine,angle:-90)
NSGraphicsContext.restoreGraphicsState()
for y: CGFloat in [731,549] {
    _ = panel(751,y-80,160,160,80,[0x33170f,0xd29e72])
    _ = panel(758,y-72,146,146,73,[0xffe3b2,0x92715b,0xecc998])
    _ = panel(769,y-62,124,124,62,[0x4c433e,0x18151a])
    _ = panel(823,y-4,16,54,8,[0xffffff,0xffdaab])
}
for y in stride(from:243,to:437,by:28) {
    _ = panel(768,CGFloat(y),126,15,7,[0x210e08,0x502513])
}
glow(280,651,180,0xffb95e,0.86)
glow(280,651,105,0xfff6b7,1)
star(196,531,35)
star(401,732,55)
star(257,757,23)

// Local y runs along the wand, toward its luminous cap.
let transform = NSAffineTransform()
transform.translateX(by:282,yBy:638)
transform.rotate(byDegrees:33)
transform.concat()
let handle = NSBezierPath(roundedRect:NSRect(x:-83,y:-1010,width:166,height:1044),xRadius:79,yRadius:35)
shadow(30,-16,color(0x08002d).withAlphaComponent(0.7)) {
    NSColor.black.setFill()
    handle.fill()
}
gradient([0x524987,0x262345,0x111129,0x0e1121,0x23233c,0x564e7d,0x252039]).draw(in:handle,angle:0)
func band(_ y:CGFloat,_ length:CGFloat,_ colors:[Int]) {
    let shape = NSBezierPath(roundedRect:NSRect(x:-83,y:y,width:166,height:length),xRadius:82,yRadius:35)
    gradient(colors).draw(in:shape,angle:0)
}
band(-301,324,[0x6a76a5,0xfbffff,0x94c3f6,0x8e72ff,0xffffff])
band(-284,310,[0x202442,0x464966,0x171631])
band(-266,298,[0xa8c8ff,0xfffffb,0xffefd7,0xc0c7da,0xfaffff,0x9dcaff])
let cap = NSBezierPath(ovalIn:.init(x:-83,y:-34,width:166,height:70))
gradient([0xffffff,0xfffafc,0xe4efff]).draw(in:cap,angle:-90)
NSColor.white.setStroke()
cap.lineWidth=4
cap.stroke()
NSGraphicsContext.restoreGraphicsState()
tile.lineWidth=3
NSColor.white.withAlphaComponent(0.28).setStroke()
tile.stroke()
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/icon.png"))
