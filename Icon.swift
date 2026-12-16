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

glow(342,745,350,0xff7cd9,0.75)
glow(342,745,246,0xffbc62,0.86)
glow(342,745,147,0xfff6b7,1)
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
star(210,684,45)
star(470,827,64)
star(270,546,27)
star(237,834,22)

// The arrow floats above the waves, to the right of the wand.
shadow(24,-12,color(0x1432c5).withAlphaComponent(0.6)) {
    let arrow = NSBezierPath()
    arrow.move(to:.init(x:735,y:811))
    arrow.line(to:.init(x:735,y:568))
    arrow.move(to:.init(x:626,y:657))
    arrow.line(to:.init(x:735,y:548))
    arrow.line(to:.init(x:844,y:657))
    arrow.lineWidth = 62
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    NSColor.white.setStroke()
    arrow.stroke()
}

// Local y runs along the wand, toward its luminous cap.
let transform = NSAffineTransform()
transform.translateX(by:347,yBy:735)
transform.rotate(byDegrees:34)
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
let upright = NSAffineTransform()
upright.translateX(by:0,yBy:-449)
upright.rotate(byDegrees:-34)
upright.translateX(by:0,yBy:449)
upright.concat()
let play = NSBezierPath()
play.move(to:.init(x:-29,y:-405))
play.line(to:.init(x:44,y:-449))
play.line(to:.init(x:-29,y:-493))
play.close()
play.lineJoinStyle = .round
play.lineWidth=13
color(0xe1faff).set()
play.fill()
play.stroke()
NSGraphicsContext.restoreGraphicsState()
tile.lineWidth=3
NSColor.white.withAlphaComponent(0.28).setStroke()
tile.stroke()
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/icon.png"))
