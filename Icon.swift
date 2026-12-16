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
_ = panel(72,72,880,880,194,[0xfcffff,0xabbdd5])
_ = panel(80,87,864,857,185,[0xe4f1ff,0xffffff,0xd8e2f1])

// Offset layers of optical glass, each with its own polished rim.
func layer(_ angle: CGFloat, _ palette: [Int]) {
    NSGraphicsContext.saveGraphicsState()
    let transform = NSAffineTransform()
    transform.translateX(by:512, yBy:512)
    transform.rotate(byDegrees:angle)
    transform.concat()
    shadow(35,-20,color(0x132e78).withAlphaComponent(0.38)) {
        let pane = panel(-265,-300,530,600,115,palette)
        NSColor.white.withAlphaComponent(0.65).setStroke()
        pane.lineWidth = 6
        pane.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
}
layer(27,[0x988bff,0x4f32db])
layer(-27,[0x30e1ff,0x0273fb])
layer(0,[0x48edff,0x039aff,0x1842d7])
let face = panel(256,226,512,575,108,[0x55edff,0x009bff,0x1746eb])
NSGraphicsContext.saveGraphicsState()
face.addClip()
let shine = NSBezierPath(ovalIn:NSRect(x:115,y:541,width:710,height:411))
NSGradient(colors:[NSColor.white.withAlphaComponent(0.16),NSColor.white.withAlphaComponent(0.02)])!.draw(in:shine,angle:60)
NSGraphicsContext.restoreGraphicsState()
shadow(18,-9,color(0x004cb5).withAlphaComponent(0.65)) {
    let arrow = NSBezierPath()
    arrow.move(to:.init(x:512,y:683))
    arrow.line(to:.init(x:512,y:437))
    arrow.move(to:.init(x:394,y:542))
    arrow.line(to:.init(x:512,y:424))
    arrow.line(to:.init(x:630,y:542))
    arrow.move(to:.init(x:398,y:329))
    arrow.line(to:.init(x:626,y:329))
    arrow.lineWidth=58
    arrow.lineJoinStyle = .round
    arrow.lineCapStyle = .round
    NSColor.white.setStroke()
    arrow.stroke()
}
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/icon.png"))
