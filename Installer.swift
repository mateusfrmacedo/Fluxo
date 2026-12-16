import AppKit

// Coordinates share the Finder window's 640 x 360 point canvas.
for scale in [1, 2] {
    let width = 640 * scale, height = 360 * scale
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:width, pixelsHigh:height,
        bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false,
        colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
    NSGraphicsContext.current!.cgContext.scaleBy(x:CGFloat(scale), y:CGFloat(scale))
    let blue = NSColor(srgbRed:0.045,green:0.44,blue:0.98,alpha:1)
    let navy = NSColor(srgbRed:0.07,green:0.14,blue:0.28,alpha:1)
    let pale = NSColor(srgbRed:0.88,green:0.94,blue:1,alpha:1)
    NSGradient(colors:[NSColor.white,pale,NSColor.white])!.draw(in:NSRect(x:0,y:0,width:640,height:360),angle:-70)
    func line(_ string: String, y: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
        let text = NSAttributedString(string:string, attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color])
        text.draw(at:NSPoint(x:(640-text.size().width)/2,y:y))
    }
    line("Instale o Fluxo",y:280,size:29,weight:.bold,color:navy)
    line("Arraste o Fluxo para a pasta Aplicativos.",y:246,size:17,weight:.regular,color:navy)
    let arrow = NSBezierPath()
    arrow.move(to:.init(x:266,y:147))
    arrow.line(to:.init(x:372,y:147))
    arrow.move(to:.init(x:350,y:169))
    arrow.line(to:.init(x:372,y:147))
    arrow.line(to:.init(x:350,y:125))
    arrow.lineWidth = 9
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    blue.setStroke()
    arrow.stroke()
    NSGraphicsContext.restoreGraphicsState()
    let suffix = scale == 2 ? "@2x" : ""
    try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/install\(suffix).png"))
}
