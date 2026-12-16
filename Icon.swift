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
let tile = panel(72,72,880,880,195,[0x1247c3,0x00bdfa,0x491bd2])
NSGraphicsContext.saveGraphicsState()
tile.addClip()
func glow(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ tint:Int,_ alpha:CGFloat) {
    let c = color(tint)
    NSGradient(colors:[c.withAlphaComponent(alpha),c.withAlphaComponent(0)])!.draw(
        fromCenter:.init(x:x,y:y),radius:0,toCenter:.init(x:x,y:y),radius:r,options:[])
}
glow(130,920,730,0x070e4f,1)
glow(860,940,580,0x21ecff,0.85)
glow(760,340,540,0x2752ff,1)

func wave(_ x:CGFloat, _ y:CGFloat, _ c1:NSPoint,_ c2:NSPoint,_ end:NSPoint,_ colors:[Int],_ angle:CGFloat) {
    let path = NSBezierPath()
    path.move(to:.init(x:x,y:y))
    path.curve(to:end,controlPoint1:c1,controlPoint2:c2)
    path.line(to:.init(x:end.x,y:0))
    path.line(to:.init(x:x,y:0))
    path.close()
    gradient(colors).draw(in:path,angle:angle)
    NSColor.white.withAlphaComponent(0.32).setStroke()
    path.lineWidth=4
    path.stroke()
}
wave(0,230,.init(x:520,y:220),.init(x:770,y:600),.init(x:1040,y:610),[0x81ffff,0x119aff,0x3720da],-75)
wave(0,580,.init(x:320,y:670),.init(x:568,y:165),.init(x:1030,y:270),[0xffaffc,0xb952ff,0x6827e6,0x3212ad],-52)
wave(0,398,.init(x:355,y:120),.init(x:710,y:480),.init(x:1040,y:440),[0x57dfff,0x3e52ff,0x190888],-86)
wave(0,320,.init(x:356,y:398),.init(x:425,y:28),.init(x:1030,y:140),[0x9178ff,0x4c1ae4,0x180867],-60)

glow(240,681,350,0xff7cd9,0.75)
glow(240,681,246,0xffbc62,0.86)
glow(240,681,147,0xfff6b7,1)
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
// Chrome rabbit ears and a warm enamel cabinet.
func aerial(_ x: CGFloat, _ y: CGFloat) {
    let wire = NSBezierPath()
    wire.move(to: .init(x:626,y:680))
    wire.line(to: .init(x:x,y:y))
    wire.lineCapStyle = .round
    wire.lineWidth = 20
    color(0x232350).setStroke()
    wire.stroke()
    wire.lineWidth = 9
    color(0xedf7ff).setStroke()
    wire.stroke()
    _ = panel(x-15,y-15,30,30,15,[0xffffff,0x8790aa])
}
aerial(498,838)
aerial(769,857)
_ = panel(559,643,135,81,40,[0x51516d,0x12112b])
for x: CGFloat in [420,765] {
    _ = panel(x,273,72,94,24,[0x130e28,0x38233d])
}
shadow(32,-20,color(0x110945).withAlphaComponent(0.65)) {
    _ = panel(333,313,553,383,67,[0xffefd1,0xe58b51,0x8f4228])
}
_ = panel(338,331,543,358,62,[0xffebc9,0xffbe80,0xf79a58])
_ = panel(357,352,400,318,66,[0x743e37,0xffddac])
_ = panel(364,362,386,300,60,[0x272032,0x181734,0x454159])
let tube = NSBezierPath(roundedRect:.init(x:382,y:380,width:350,height:264),xRadius:86,yRadius:74)
gradient([0x102866,0x1375ca,0x1acbfa,0x164196]).draw(in:tube,angle:-90)
NSGraphicsContext.saveGraphicsState()
tube.addClip()
glow(552,513,182,0x83ffff,0.85)
for y in stride(from:384,to:644,by:11) {
    NSColor.white.withAlphaComponent(0.12).setFill()
    NSRect(x:380,y:y,width:357,height:3).fill()
}
let shine = NSBezierPath(ovalIn:.init(x:348,y:548,width:397,height:160))
NSGradient(colors:[NSColor.white.withAlphaComponent(0.45),NSColor.white.withAlphaComponent(0.03)])!.draw(in:shine,angle:-90)
NSGraphicsContext.restoreGraphicsState()
for y: CGFloat in [603,510] {
    _ = panel(770,y-41,82,82,41,[0x723322,0xffedb5])
    _ = panel(776,y-34,70,70,35,[0x574652,0x211d30])
    _ = panel(806,y-3,10,30,5,[0xffffff,0xffddaa])
}
for y in stride(from:374,to:456,by:18) {
    _ = panel(779,CGFloat(y),65,9,4,[0x612c28,0xaf5a37])
}
star(148,535,30)
star(363,806,60)
star(202,430,20)
star(175,795,22)

// Local y runs along the wand, toward its luminous cap.
let transform = NSAffineTransform()
transform.translateX(by:239,yBy:672)
transform.rotate(byDegrees:29)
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
