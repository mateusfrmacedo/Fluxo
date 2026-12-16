import AppKit
let image = NSImage(size: NSSize(width:1024,height:1024))
image.lockFocus()
let tile = NSBezierPath(roundedRect: NSRect(x:72,y:72,width:880,height:880), xRadius:202,yRadius:202)
NSGradient(colors:[NSColor(srgbRed:0.18,green:0.85,blue:1,alpha:1),NSColor(srgbRed:0.02,green:0.43,blue:1,alpha:1),NSColor(srgbRed:0.19,green:0.17,blue:0.83,alpha:1)])!.draw(in:tile,angle:-65)
NSColor.white.set()
let arrow = NSBezierPath()
arrow.move(to:NSPoint(x:512,y:777))
arrow.line(to:NSPoint(x:512,y:393))
arrow.move(to:NSPoint(x:319,y:564))
arrow.line(to:NSPoint(x:512,y:371))
arrow.line(to:NSPoint(x:705,y:564))
arrow.move(to:NSPoint(x:299,y:234))
arrow.line(to:NSPoint(x:725,y:234))
arrow.lineWidth=84
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
arrow.stroke()
image.unlockFocus()
try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/icon.png"))
