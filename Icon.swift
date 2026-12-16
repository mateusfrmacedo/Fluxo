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
// Walnut veneer with long pores following the grain.
let face = panel(81,93,862,849,186,[0xad7049,0x85462b,0x66351f])
NSGraphicsContext.saveGraphicsState()
face.addClip()
var seed: UInt64 = 731
func randomUnit() -> CGFloat {
    seed = seed &* 6364136223846793005 &+ 1
    return CGFloat(seed >> 40)/16777216
}
for i in 0..<1800 {
    let grain = NSBezierPath()
    let base = randomUnit()*910+60
    let start = randomUnit()*1200-300
    let phase = randomUnit()*0.5
    for j in 0...50 {
        let x = start+CGFloat(j)*9
        let d = (x-508)/140
        let y = base+6*sin(x/117+base/39)+3*cos(x/58+base/31+phase)+15*exp(-d*d)*sin(base/19)
        if j == 0 { grain.move(to:.init(x:x,y:y)) } else { grain.line(to:.init(x:x,y:y)) }
    }
    color(i%3 == 0 ? 0xffcb7d : 0x210906).withAlphaComponent(randomUnit()*0.14).setStroke()
    grain.lineWidth = randomUnit()*2.4+0.3
    grain.stroke()
}
glow(300,960,510,0xffcc86,0.28)
glow(904,122,470,0x1d0902,0.44)
face.lineWidth=14
NSColor.black.withAlphaComponent(0.18).setStroke()
face.stroke()
NSGraphicsContext.restoreGraphicsState()
let brass = [0xffedc9,0x997455,0x47322b,0xa98a64,0xffdea0]
NSGraphicsContext.saveGraphicsState()
let screenScale = NSAffineTransform()
screenScale.translateX(by:446,yBy:514)
screenScale.scaleX(by:1.18,yBy:1.21)
screenScale.translateX(by:-426,yBy:-516)
screenScale.concat()
_ = panel(132,193,586,648,132,[0x371609,0x24170d,0xc08551])
_ = panel(135,199,580,638,130,brass)
_ = panel(140,204,570,628,125,[0x191616,0x302926,0x665950])
_ = panel(145,208,561,619,130,[0x060609,0x171618,0x423a37])
let tube = NSBezierPath()
tube.move(to:.init(x:427,y:817))
tube.curve(to:.init(x:697,y:516),controlPoint1:.init(x:671,y:817),controlPoint2:.init(x:697,y:785))
tube.curve(to:.init(x:427,y:217),controlPoint1:.init(x:697,y:254),controlPoint2:.init(x:670,y:217))
tube.curve(to:.init(x:155,y:516),controlPoint1:.init(x:176,y:217),controlPoint2:.init(x:155,y:252))
tube.curve(to:.init(x:427,y:817),controlPoint1:.init(x:155,y:780),controlPoint2:.init(x:181,y:817))
tube.close()
tube.lineWidth=16
color(0x0d0e11).setStroke()
tube.stroke()
NSGraphicsContext.saveGraphicsState()
tube.addClip()
let bars = [0xfff9e9,0xffdb32,0x2aeeee,0x4bde77,0xed49c7,0xfd4643,0x416eff]
// Draw adjacent bars from the right so their shared edges follow the glass.
for i in (0..<7).reversed() {
    let x = CGFloat(i+1)*78+154
    let strip = NSBezierPath()
    strip.move(to:.init(x:150,y:208))
    strip.line(to:.init(x:x,y:208))
    let bow = (x-426)*0.11
    strip.curve(to:.init(x:x,y:830),controlPoint1:.init(x:x+bow,y:400),controlPoint2:.init(x:x+bow,y:635))
    strip.line(to:.init(x:150,y:830))
    color(bars[i]).setFill()
    strip.fill()
}
for y in stride(from:208,to:832,by:8) {
    NSColor.black.withAlphaComponent(0.18).setFill()
    NSRect(x:150,y:y,width:560,height:2).fill()
}
for x in stride(from:150,to:710,by:5) {
    NSColor.black.withAlphaComponent(0.1).setFill()
    NSRect(x:x,y:200,width:1,height:640).fill()
}
for angle: CGFloat in [0,90] {
    let dark = color(0x081126)
    NSGradient(colors:[dark.withAlphaComponent(0.78),dark.withAlphaComponent(0.06),.clear,dark.withAlphaComponent(0.06),dark.withAlphaComponent(0.82)])!.draw(in:tube,angle:angle)
}
let reflection = NSBezierPath(ovalIn:.init(x:56,y:643,width:671,height:322))
NSGradient(colors:[NSColor.white.withAlphaComponent(0.48),NSColor.white.withAlphaComponent(0.04)])!.draw(in:reflection,angle:-60)
tube.lineWidth=23
NSColor.black.withAlphaComponent(0.25).setStroke()
tube.stroke()
tube.lineWidth=6
NSColor.white.withAlphaComponent(0.25).setStroke()
tube.stroke()
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.restoreGraphicsState()

// Bakelite control panel, graduated dials and slotted speaker.
NSGraphicsContext.saveGraphicsState()
let controls = NSAffineTransform()
controls.translateX(by:860,yBy:516)
controls.scaleX(by:0.79,yBy:0.79)
controls.translateX(by:-831,yBy:-516)
controls.concat()
_ = panel(749,201,164,632,62,[0x321d14,0xb78457])
_ = panel(754,209,154,617,57,[0x40342e,0x1d1818,0x312621])
for y: CGFloat in [727,541] {
    for i in -10...10 {
        let a = CGFloat(i)*0.25
        let mark = NSBezierPath()
        let r: CGFloat = i%2 == 0 ? 61 : 65
        mark.move(to:.init(x:831+sin(a)*r,y:y+cos(a)*r))
        mark.line(to:.init(x:831+sin(a)*71,y:y+cos(a)*71))
        mark.lineWidth = 3
        color(0xe6c490).setStroke()
        mark.stroke()
    }
    shadow(9,-7,.black) {
        _ = panel(774,y-57,114,114,57,brass)
    }
    _ = panel(782,y-49,98,98,49,[0x554e49,0x1a1919,0x373231])
    NSGraphicsContext.saveGraphicsState()
    let turn = NSAffineTransform()
    turn.translateX(by:831,yBy:y)
    turn.rotate(byDegrees:y > 600 ? -32 : 48)
    turn.concat()
    let grip = NSBezierPath(roundedRect:NSRect(x:-15,y:-45,width:30,height:90),xRadius:9,yRadius:9)
    gradient([0x0a0909,0x897965,0x403833,0x100f0f]).draw(in:grip,angle:0)
    _ = panel(-4,12,8,29,4,[0xfff9de,0xffdeab])
    NSGraphicsContext.restoreGraphicsState()
}
for row in 0..<10 {
    let y = CGFloat(278+row*17)
    let w: CGFloat = row == 0 || row == 9 ? 98 : 114
    _ = panel(831-w/2,y,w,12,6,[0x100c0b,0x090707,0x6b5746])
}
_ = panel(812,228,38,30,15,[0x161110,0x796551])
glow(831,244,32,0xff2900,0.7)
_ = panel(820,233,22,22,11,[0xffd18a,0xff2200,0x9d1000])
NSGraphicsContext.restoreGraphicsState()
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
