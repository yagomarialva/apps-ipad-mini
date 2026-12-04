import AppKit
import Foundation

func renderEmojiIcon(emoji: String, bg1: NSColor, bg2: NSColor, outDir: String) {
    let sizes: [(String, Int)] = [("Icon-76.png", 76), ("Icon-76@2x.png", 152), ("Icon-60@2x.png", 120)]
    for (name, sz) in sizes {
        let s = CGFloat(sz)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: sz, pixelsHigh: sz, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let rect = NSRect(x: 0, y: 0, width: s, height: s)
        let grad = NSGradient(starting: bg1, ending: bg2)!
        grad.draw(in: rect, angle: -45)

        let fontSize = s * 0.58
        let attr: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: fontSize)
        ]
        let str = NSAttributedString(string: emoji, attributes: attr)
        let szTxt = str.size()
        let pt = NSPoint(x: (s - szTxt.width) / 2.0, y: (s - szTxt.height) / 2.0)
        str.draw(at: pt)
        NSGraphicsContext.restoreGraphicsState()

        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: "\(outDir)/\(name)"))
        }
    }
}

let base = "/Volumes/320GB/Documents/Projects/ipad-native-apps/Icons"
func hex(_ v: UInt32) -> NSColor {
    return NSColor(red: CGFloat((v >> 16) & 0xFF)/255.0, green: CGFloat((v >> 8) & 0xFF)/255.0, blue: CGFloat(v & 0xFF)/255.0, alpha: 1.0)
}

renderEmojiIcon(emoji: "🛒", bg1: hex(0xFF6B6B), bg2: hex(0xFCA311), outDir: "\(base)/Hestia")
renderEmojiIcon(emoji: "🎬", bg1: hex(0x0A0A0F), bg2: hex(0x1A1A2E), outDir: "\(base)/CineVault")
renderEmojiIcon(emoji: "⛏️", bg1: hex(0x7C3AED), bg2: hex(0x2563EB), outDir: "\(base)/MrScrapper")
print("Rendered Hestia, CineVault, MrScrapper frontend icons")
