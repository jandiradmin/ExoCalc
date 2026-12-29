// All icon sizes for Windows, Android, Chrome, Sheets and the docs page, drawn from the SVGs in this folder.
// Run from the repository root: swift design/icon-2027/make-sizes.swift
import AppKit

let D = "design/icon-2027/"
let square = NSImage(contentsOfFile: D + "icon-ios.svg")!   // full square, no rounding
let mac = NSImage(contentsOfFile: D + "icon-mac.svg")!      // 824 px tile, 100 px margin
let dark = NSColor(srgbRed: 0x16 / 255, green: 0x1A / 255, blue: 0x22 / 255, alpha: 1)

/// `scale` — the drawing's side in parts of the picture's side (1024/824 cuts the Mac margin off).
func png(_ im: NSImage, _ size: Int, scale: CGFloat = 1, fill: Bool = false, circle: Bool = false) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let c = NSGraphicsContext(bitmapImageRep: rep)!
    c.imageInterpolation = .high
    NSGraphicsContext.current = c
    let s = CGFloat(size), all = NSRect(x: 0, y: 0, width: s, height: s)
    if circle { NSBezierPath(ovalIn: all).addClip() }
    if fill { dark.set(); all.fill() }
    let w = s * scale
    im.draw(in: NSRect(x: (s - w) / 2, y: (s - w) / 2, width: w, height: w))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}
func save(_ d: Data, _ path: String) { try! d.write(to: URL(fileURLWithPath: path)) }
let full: CGFloat = 1024.0 / 824
func tile(_ n: Int) -> Data { png(mac, n, scale: full) }

func ico(_ sizes: [Int]) -> Data {
    let pics = sizes.map(tile)
    var d = Data(), at = 6 + 16 * sizes.count
    func u16(_ v: Int) { d.append(contentsOf: [UInt8(v & 255), UInt8(v >> 8 & 255)]) }
    func u32(_ v: Int) { u16(v & 0xFFFF); u16(v >> 16) }
    u16(0); u16(1); u16(sizes.count)
    for (n, p) in zip(sizes, pics) {
        d.append(contentsOf: [UInt8(n & 255), UInt8(n & 255), 0, 0]); u16(1); u16(32); u32(p.count); u32(at)
        at += p.count
    }
    pics.forEach { d.append($0) }
    return d
}

// Windows
let W = "windows/src-tauri/icons/"
save(tile(32), W + "32x32.png"); save(tile(128), W + "128x128.png"); save(tile(256), W + "128x128@2x.png"); save(tile(512), W + "icon.png")
save(ico([32, 16, 24, 48, 64, 256]), W + "icon.ico")   // Tauri: 32 px first

// Android: the frame stays inside the safe circle (33 of 108 dp), the dark background fills any launcher shape
let R = "windows/src-tauri/gen/android/app/src/main/res/mipmap-"
for (d, k) in [("mdpi", 1.0), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)] {
    save(png(square, Int(108 * k), scale: 0.5, fill: true), R + d + "/ic_launcher_foreground.png")
    save(tile(Int(48 * k)), R + d + "/ic_launcher.png")
    save(png(square, Int(48 * k), scale: 0.8, fill: true, circle: true), R + d + "/ic_launcher_round.png")
}
save(png(square, 512), "windows/play/icon-512.png")

// Chrome (128: with a margin, as the store asks), Sheets
for n in [16, 32, 48] { save(tile(n), "chrome/icons/\(n).png") }
save(png(mac, 128), "chrome/icons/128.png")
for n in [32, 48, 96, 128] { save(tile(n), "sheets/marketplace/icon-\(n).png") }

// Docs page (docs/media is also the source for exokey.top/media/exocalc)
let M = "docs/media/"
save(png(square, 180), M + "apple-touch-icon.png"); save(tile(192), M + "icon-192.png"); save(tile(512), M + "icon-512.png")
save(png(mac, 1024), M + "icon.png"); save(png(square, 512, scale: 0.8, fill: true), M + "icon-maskable-512.png")
save(ico([16, 32, 48]), M + "favicon.ico"); save(ico([16, 32, 48]), "docs/favicon.ico")
// The Mac drawing without its margin
let svg = try! String(contentsOfFile: D + "icon-mac.svg", encoding: .utf8).replacingOccurrences(of: "viewBox=\"0 0 1024 1024\"", with: "viewBox=\"100 100 824 824\"")
precondition(svg.contains("100 100 824 824"))
for f in ["icon.svg", "favicon.svg"] { save(Data(svg.utf8), M + f) }
