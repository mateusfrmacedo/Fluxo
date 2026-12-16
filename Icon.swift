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
_ = panel(72,72,880,880,194,[0xffffff,0xd2d7df])
_ = panel(76,84,872,864,190,[0xffffff,0xe8ebef])
_ = panel(112,344,800,570,150,[0xaabfce,0xffffff])
shadow(24,0,color(0x00bfff)) {
    _ = panel(132,364,760,530,132,[0x0056ff,0x00afff,0x01dce6])
}
let screen = panel(143,375,738,508,123,[0x238bff,0x02ceff,0x00ebeb])
NSGraphicsContext.saveGraphicsState()
screen.addClip()
for i in 0..<22 {
    let line = NSBezierPath(roundedRect:NSRect(x:155,y:CGFloat(392+22*i),width:714,height:10),xRadius:5,yRadius:5)
    NSColor.white.withAlphaComponent(0.05+CGFloat(i)*0.014).setFill()
    line.fill()
}
NSGraphicsContext.restoreGraphicsState()
NSColor.white.withAlphaComponent(0.75).setStroke()
screen.lineWidth = 4
screen.stroke()
shadow(24,-9,color(0x0060b5)) {
    let arrow = NSBezierPath()
    arrow.move(to:.init(x:512,y:770))
    arrow.line(to:.init(x:512,y:510))
    arrow.move(to:.init(x:391,y:620))
    arrow.line(to:.init(x:512,y:499))
    arrow.line(to:.init(x:633,y:620))
    arrow.lineWidth=66
    arrow.lineJoinStyle = .round
    arrow.lineCapStyle = .round
    NSColor.white.setStroke()
    arrow.stroke()
}
for x in [202,620] {
    for row in 0..<3 {
        for i in 0..<6 {
            _ = panel(CGFloat(x+i*38+row%2*12),CGFloat(171+row*34),16,16,8,[0x85909c,0xffffff])
        }
    }
}
shadow(16,-10,NSColor.black.withAlphaComponent(0.25)) {
    _ = panel(413,114,198,198,99,[0xffffff,0xf7f8fa])
}
_ = panel(424,125,176,176,88,[0xdcdfe3,0xffffff])
_ = panel(504,216,16,69,8,[0x3d4b56,0x838a94])
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/icon.png"))
