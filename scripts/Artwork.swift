import AppKit
let root = "docs/"
func color(_ n:Int) -> NSColor {
    NSColor(srgbRed:CGFloat(n>>16)/255, green:CGFloat((n>>8)&255)/255, blue:CGFloat(n&255)/255, alpha:1)
}
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:r,yRadius:r)
}
func fill(_ p:NSBezierPath,_ n:Int) { color(n).setFill(); p.fill() }
func grad(_ p:NSBezierPath,_ a:Int,_ b:Int) { NSGradient(starting:color(a),ending:color(b))!.draw(in:p,angle:90) }
func line(_ p:NSBezierPath,_ n:Int,_ w:CGFloat) { color(n).setStroke(); p.lineWidth=w; p.lineCapStyle = .round; p.lineJoinStyle = .round; p.stroke() }
func path(_ pts:[(CGFloat,CGFloat)]) -> NSBezierPath {
    let p=NSBezierPath()
    for (i,t) in pts.enumerated() {
        let v=NSPoint(x:t.0,y:t.1)
        if i==0 { p.move(to:v) } else { p.line(to:v) }
    }
    return p
}
func canvas(_ w:Int,_ h:Int,_ scale:CGFloat,_ name:String,_ draw:()->Void) {
    let b=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx=NSGraphicsContext(bitmapImageRep:b)!
    NSGraphicsContext.current=ctx
    ctx.cgContext.translateBy(x:0,y:CGFloat(h))
    ctx.cgContext.scaleBy(x:scale,y:-scale)
    NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx.cgContext,flipped:true)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! b.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name))
}
func icon() {
    grad(rect(100,100,824,824,190),0x255872,0x071124)
    line(rect(110,110,804,804,181),0x36758a,10)
    grad(rect(130,130,764,764,161),0x16344d,0x080f22)
    for i in [-1,1] {
        for (j,h) in [116,240,68].enumerated() {
            let x=512+CGFloat(i*(223+j*53))
            grad(rect(x-16,486-CGFloat(h)/2,32,CGFloat(h),16),0x96fff1,0x00b7c9)
        }
    }
    let arc=NSBezierPath()
    arc.move(to:NSPoint(x:341,y:480))
    arc.curve(to:NSPoint(x:683,y:480),controlPoint1:NSPoint(x:341,y:740),controlPoint2:NSPoint(x:683,y:740))
    line(arc,0xffcb69,46)
    line(path([(512,681),(512,766)]),0xffcb69,46)
    grad(rect(402,215,220,381,110),0xfff3bd,0xf5a435)
    grad(rect(392,749,240,44,22),0xffe399,0xf3a235)
    for y in [331,395,459] {
        for x in [399,559] { fill(rect(CGFloat(x),CGFloat(y),66,25,12),0x12283d) }
    }
    fill(path([(512,247),(522,276),(546,285),(522,294),(512,323),(502,294),(478,285),(502,276)]),0xfffcdd)
}
for n in [16,32,128,256,512] {
    for s in 1...2 {
        let name="build/WoWStimme.iconset/icon_\(n)x\(n)" + (s==2 ? "@2x" : "") + ".png"
        canvas(n*s,n*s,CGFloat(n*s)/1024,name,icon)
    }
}
let white=0xf2f7ff, aqua=0x65e5da, gold=0xffcf78, muted=0xb7c9db
func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ ink:Int=white,_ weight:NSFont.Weight = .regular) {
    (s as NSString).draw(at:NSPoint(x:x,y:y),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color(ink)])
}
func diagram() {
    grad(rect(0,0,1440,1192,0),0x10243a,0x080f20)
    NSGraphicsContext.saveGraphicsState()
    let g=NSGraphicsContext.current!.cgContext
    g.translateBy(x:36,y:24); g.scaleBy(x:0.115,y:0.115); icon()
    NSGraphicsContext.restoreGraphicsState()
    text("WoWStimme",166,34,44,white,.bold)
    text("Vom DualSense in den WoW-Chat",168,91,23,muted)
    text("MACOS    /    WOW FOREVER",1090,65,18,aqua,.bold)
    func card(_ x:CGFloat,_ tag:String,_ title:String,_ rows:[String]) {
        fill(rect(x,205,410,222,22),0x19334c)
        text(tag,x+25,228,17,aqua,.bold)
        text(title,x+25,263,29,white,.bold)
        for (i,s) in rows.enumerated() { text(s,x+25,315+CGFloat(i)*31,20,muted) }
    }
    text("01    SO FUNKTIONIERT ES",50,156,18,gold,.bold)
    card(50,"DUALSENSE  +  MIKROFON","Aufnahme",["GameController meldet den Druck.","AVAudioEngine nimmt auf, bis du","das Touchpad loslässt."])
    card(515,"MAC  /  WOWSTIMME","Lokale Spracherkennung",["Apple Speech erkennt Deutsch.","Der WoW-Wortschatz korrigiert","Begriffe wie „Shadowfang Keep“."])
    card(980,"WOW  /  ADD-ON","Chat und Entwurf",["Das Add-on bindet Ctrl ⇧ F10 an","OPENCHAT und filtert F10-Zeichen.","Die App fügt das Diktat mit ⌘V ein."])
    for x:CGFloat in [473,938] {
        line(path([(x,316),(x+28,316)]),aqua,4)
        line(path([(x+18,306),(x+28,316),(x+18,326)]),aqua,4)
    }
    text("02    BEDIENUNG MIT MANUELLER BESTÄTIGUNG",50,469,18,gold,.bold)
    fill(rect(50,515,1340,145,22),0x11283c)
    for (i,item) in [("Halten","Touchpad drücken","und sprechen."),("Loslassen","Auf den Text im","Chatfeld warten."),("Prüfen","Text und Kanal prüfen.","Esc verwirft den Entwurf."),("Kurz klicken","Innerhalb von 30 s für","maximal 0,6 s drücken.")].enumerated() {
        let x=CGFloat(80+i*331)
        text(String(i+1),x,537,27,aqua,.bold)
        text(item.0,x+40,537,27,white,.bold)
        text(item.1,x+40,581,20,muted)
        text(item.2,x+40,609,20,muted)
    }
    text("03    NACH DEM ZWEITEN KLICK",50,702,18,gold,.bold)
    let steps=[("Chat aktivieren","Nach 220 ms ruft die App erneut","OPENCHAT auf. WoW gibt dem","Chatfeld den Tastaturfokus."),("Text vergleichen","Die App liest den Text mit ⌘A","und ⌘C zurück. Bei Abweichung","bleibt der Entwurf stehen."),("Senden und weiterspielen","Bei gleichem Text drückt die App","einmal Enter und kurz danach Esc.","Der linke Stick ist wieder frei.")]
    for (i,m) in steps.enumerated() {
        let x=CGFloat(50+465*i)
        line(path([(x,754),(x,888)]),aqua,4)
        text(m.0,x+22,750,25,white,.bold)
        text(m.1,x+22,793,20,muted)
        text(m.2,x+22,822,20,muted)
        text(m.3,x+22,851,20,muted)
    }
    for x:CGFloat in [473,938] {
        line(path([(x,816),(x+24,816)]),aqua,4)
        line(path([(x+14,806),(x+24,816),(x+14,826)]),aqua,4)
    }
    fill(rect(50,930,1340,164,22),0x19334c)
    text("Andere Betriebsarten",78,950,25,gold,.bold)
    text("Simulation",78,997,21,aqua,.bold)
    text("Die App blockiert Enter. WoWs eigene Sendetasten bleiben aktiv.",304,997,21)
    text("Automatik",78,1040,21,aqua,.bold)
    text("Optional im Mikrofonmenü. Bei Textgleichheit sendet die App ohne zweiten Klick.",304,1040,21)
    text("WoW muss im Vordergrund bleiben. Die App prüft den Text. Kanal und Empfänger prüfst du selbst.",50,1130,21,gold,.medium)
}
canvas(2880,2384,2,root+"Architektur.png",diagram)
canvas(900,745,0.625,"build/diagram-preview.png",diagram)
