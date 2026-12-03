// Uygulama ikonu: tasarımcının WASD ikonunun kenara kadar dolu (full-bleed) hali.
// macOS 26+ boşluklu/gölgeli ikonları gri plakaya koyduğu için tuval tamamen opak çizilir;
// köşe yuvarlatmasını macOS kendisi yapar. Koordinatlar sol-üst köşeye göre 0–1 oranıdır.
import AppKit

let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func hex(_ v: Int) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
            blue: CGFloat(v & 255) / 255, alpha: 1)
}
let ink = hex(0x0b0d12), red = hex(0xc41212), maroon = hex(0x7a0838)
let visor = hex(0x92dcf2), visorDk = hex(0x4f97b6), key = hex(0xeef1f6), keySide = hex(0xa7b0c3)

func draw(_ s: CGFloat) {
    // sol-üst oranlarını AppKit dikdörtgenine çevir
    func r(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> NSRect {
        NSRect(x: x0 * s, y: s - y1 * s, width: (x1 - x0) * s, height: (y1 - y0) * s)
    }
    func rr(_ rect: NSRect, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    }

    // Zemin: alt bordo bant + üstte kırmızı gövde (alt köşeleri yuvarlak)
    maroon.setFill(); NSRect(x: 0, y: 0, width: s, height: s).fill()
    red.setFill()
    rr(r(-0.30, -0.30, 1.30, 0.927), 0.0).fill()  // önce düz doldur, sonra alt köşeleri oy
    maroon.setFill()
    let cornerR = 0.20 * s
    for leftSide in [true, false] {
        // alt köşelerde kırmızının yuvarlak bitişi
        let box = leftSide ? r(0, 0.927 - 0.20, 0.20, 0.927) : r(0.80, 0.927 - 0.20, 1.0, 0.927)
        let p = NSBezierPath()
        if leftSide {
            p.move(to: NSPoint(x: box.minX, y: box.minY))
            p.line(to: NSPoint(x: box.minX, y: box.maxY))
            p.appendArc(withCenter: NSPoint(x: box.maxX, y: box.maxY), radius: cornerR, startAngle: 180, endAngle: 270)
            p.close()
        } else {
            p.move(to: NSPoint(x: box.maxX, y: box.minY))
            p.line(to: NSPoint(x: box.minX, y: box.minY))
            p.appendArc(withCenter: NSPoint(x: box.minX, y: box.maxY), radius: cornerR, startAngle: 270, endAngle: 360)
            p.close()
        }
        p.fill()
    }

    // Sol üstteki parlama
    NSColor(white: 1, alpha: 0.24).setFill()
    let hl = r(0.090, 0.065, 0.333, 0.142)
    rr(hl, hl.height / 2).fill()

    // Vizör: siyah çerçeve, açık mavi, sağ-altta koyu hilal, beyaz parlama
    let vOuter = r(0.206, 0.145, 0.793, 0.472)
    ink.setFill(); rr(vOuter, vOuter.height / 2).fill()
    let t = 0.027 * s
    let vInner = vOuter.insetBy(dx: t, dy: t)
    let innerPath = rr(vInner, vInner.height / 2)
    NSGraphicsContext.saveGraphicsState()
    innerPath.addClip()
    visorDk.setFill(); vInner.fill()
    let light = NSRect(x: vInner.minX - 0.10 * s, y: vInner.minY + 0.050 * s,
                       width: vInner.width + 0.10 * s - 0.085 * s, height: vInner.height + 0.10 * s - 0.050 * s)
    visor.setFill(); rr(light, light.height / 2.2).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSColor.white.setFill()
    let vh = r(0.323, 0.221, 0.566, 0.300)
    rr(vh, vh.height / 2).fill()

    // WASD tuş kapakları
    let font = NSFont(name: "Arial Rounded MT Bold", size: 0.075 * s) ?? .boldSystemFont(ofSize: 0.075 * s)
    func keycap(_ letter: String, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) {
        let outer = r(x0, y0, x1, y1)
        let kt = 0.019 * s
        ink.setFill(); rr(outer, 0.034 * s).fill()
        let side = NSRect(x: outer.minX + kt, y: outer.minY + 0.030 * s,
                          width: outer.width - 2 * kt, height: outer.height - kt - 0.030 * s)
        keySide.setFill(); rr(side, 0.020 * s).fill()
        let face = NSRect(x: side.minX, y: side.minY + 0.022 * s, width: side.width, height: side.height - 0.022 * s)
        key.setFill(); rr(face, 0.020 * s).fill()
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
        let str = NSAttributedString(string: letter, attributes: attrs)
        let z = str.size()
        str.draw(at: NSPoint(x: face.midX - z.width / 2, y: face.midY - z.height / 2 + 0.002 * s))
    }
    keycap("W", 0.433, 0.521, 0.565, 0.690)
    keycap("A", 0.284, 0.692, 0.416, 0.861)
    keycap("S", 0.433, 0.692, 0.565, 0.861)
    keycap("D", 0.581, 0.692, 0.713, 0.861)
}

let specs: [(String, Int)] = [("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024)]
for (name, px) in specs {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    draw(CGFloat(px))
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}
