#!/usr/bin/env swift

// Generates Le Tiroir's app icon: a warm walnut drawer face with a brass label-holder
// (a card-catalog "pull") across its middle, a cream index card peeking from the slot, and
// two brass knobs — a single drawer of a writer's card catalog, half-open. The whole concept
// of the app in one glyph.
//
// Run from the project root: `swift scripts/make-icon.swift`
// Writes icon-1024.png into LeTiroir/Resources/Assets.xcassets/AppIcon.appiconset.

import AppKit
import CoreGraphics
import Foundation

// MARK: - Palette (matches Theme.swift)

let walnutTop = CGColor(srgbRed: 0.231, green: 0.169, blue: 0.118, alpha: 1)  // lit walnut
let walnutBot = CGColor(srgbRed: 0.118, green: 0.082, blue: 0.055, alpha: 1)  // shadowed base
let drawer    = CGColor(srgbRed: 0.290, green: 0.212, blue: 0.149, alpha: 1)  // drawer face
let drawerEdge = CGColor(srgbRed: 0.176, green: 0.125, blue: 0.082, alpha: 1) // recessed edge
let brass     = CGColor(srgbRed: 0.776, green: 0.612, blue: 0.310, alpha: 1)  // #C69C4F
let brassHi   = CGColor(srgbRed: 0.886, green: 0.741, blue: 0.451, alpha: 1)  // brass highlight
let brassLo   = CGColor(srgbRed: 0.557, green: 0.420, blue: 0.196, alpha: 1)  // brass deep
let card      = CGColor(srgbRed: 0.961, green: 0.937, blue: 0.882, alpha: 1)  // index-card cream
let inkLine   = CGColor(srgbRed: 0.557, green: 0.420, blue: 0.196, alpha: 0.55)

func renderIcon(pixelSize: Int) -> Data {
    let size = CGFloat(pixelSize)
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: pixelSize, height: pixelSize,
        bitsPerComponent: 8, bytesPerRow: 0, space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("CGContext init failed") }

    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    // Background squircle in walnut.
    let corner = size * 0.2237
    let bg = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.saveGState()
    ctx.addPath(bg); ctx.clip()
    ctx.setFillColor(walnutBot); ctx.fill(rect)
    if let grad = CGGradient(colorsSpace: cs, colors: [walnutTop, walnutBot] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])
    }

    // Faint vertical wood-grain streaks.
    var rng = SystemRandomNumberGenerator()
    ctx.setLineWidth(size * 0.004)
    for _ in 0..<26 {
        let x = CGFloat.random(in: 0...size, using: &rng)
        let alpha = CGFloat.random(in: 0.02...0.06, using: &rng)
        ctx.setStrokeColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: alpha))
        ctx.move(to: CGPoint(x: x, y: 0))
        ctx.addLine(to: CGPoint(x: x + CGFloat.random(in: -size*0.02...size*0.02, using: &rng), y: size))
        ctx.strokePath()
    }

    // The drawer face — a rounded panel inset from the edges.
    let inset = size * 0.135
    let drawerRect = CGRect(x: inset, y: size * 0.2, width: size - inset*2, height: size * 0.6)
    let drawerR = size * 0.05
    let drawerPath = CGPath(roundedRect: drawerRect, cornerWidth: drawerR, cornerHeight: drawerR, transform: nil)

    // Recessed shadow behind the drawer.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -size*0.006), blur: size * 0.03, color: CGColor(srgbRed: 0,green: 0,blue: 0,alpha: 0.5))
    ctx.addPath(drawerPath)
    ctx.setFillColor(drawerEdge)
    ctx.fillPath()
    ctx.restoreGState()

    // Drawer face fill with a subtle top-light.
    ctx.saveGState()
    ctx.addPath(drawerPath); ctx.clip()
    if let grad = CGGradient(colorsSpace: cs, colors: [drawer, drawerEdge] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: drawerRect.maxY), end: CGPoint(x: 0, y: drawerRect.minY), options: [])
    }
    ctx.restoreGState()

    // A cream index card peeking up out of the drawer slot at the top.
    let cardW = drawerRect.width * 0.62
    let cardH = size * 0.16
    let cardRect = CGRect(x: drawerRect.midX - cardW/2,
                          y: drawerRect.maxY - cardH * 0.42,
                          width: cardW, height: cardH)
    let cardPath = CGPath(roundedRect: cardRect, cornerWidth: size*0.012, cornerHeight: size*0.012, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: size*0.006), blur: size * 0.02, color: CGColor(srgbRed: 0,green: 0,blue: 0,alpha: 0.4))
    ctx.addPath(cardPath); ctx.setFillColor(card); ctx.fillPath()
    ctx.restoreGState()
    // Two ruled lines on the visible card top.
    ctx.saveGState()
    ctx.addPath(cardPath); ctx.clip()
    ctx.setStrokeColor(inkLine)
    ctx.setLineWidth(size * 0.005)
    for i in 0..<2 {
        let y = cardRect.maxY - cardH*0.30 - CGFloat(i) * cardH*0.22
        ctx.move(to: CGPoint(x: cardRect.minX + cardW*0.1, y: y))
        ctx.addLine(to: CGPoint(x: cardRect.maxX - cardW*0.1, y: y))
        ctx.strokePath()
    }
    ctx.restoreGState()

    // The brass label-holder — the card-catalog "pull" — across the drawer's middle.
    let plateW = drawerRect.width * 0.5
    let plateH = size * 0.115
    let plateRect = CGRect(x: drawerRect.midX - plateW/2,
                           y: drawerRect.midY - plateH/2 - size*0.01,
                           width: plateW, height: plateH)
    let plateR = plateH * 0.28
    let platePath = CGPath(roundedRect: plateRect, cornerWidth: plateR, cornerHeight: plateR, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: size*0.004), blur: size*0.012, color: CGColor(srgbRed: 0,green: 0,blue: 0,alpha: 0.45))
    ctx.addPath(platePath); ctx.clip()
    if let grad = CGGradient(colorsSpace: cs, colors: [brassHi, brass, brassLo] as CFArray, locations: [0, 0.5, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: plateRect.maxY), end: CGPoint(x: 0, y: plateRect.minY), options: [])
    }
    ctx.restoreGState()
    // Plate bevel.
    ctx.addPath(platePath)
    ctx.setStrokeColor(brassLo)
    ctx.setLineWidth(size * 0.004)
    ctx.strokePath()

    // The inner window of the label-holder (a darker slot where a label card sits).
    let windowRect = plateRect.insetBy(dx: plateW*0.07, dy: plateH*0.24)
    let windowPath = CGPath(roundedRect: windowRect, cornerWidth: plateR*0.6, cornerHeight: plateR*0.6, transform: nil)
    ctx.addPath(windowPath)
    ctx.setFillColor(card)
    ctx.fillPath()
    // A single ruled label line in the window.
    ctx.setStrokeColor(inkLine)
    ctx.setLineWidth(size * 0.006)
    ctx.move(to: CGPoint(x: windowRect.minX + windowRect.width*0.12, y: windowRect.midY))
    ctx.addLine(to: CGPoint(x: windowRect.maxX - windowRect.width*0.12, y: windowRect.midY))
    ctx.strokePath()

    // Two round brass knobs flanking the pull, low on the drawer.
    let knobR = size * 0.028
    let knobY = drawerRect.minY + drawerRect.height * 0.18
    for dx in [-1.0, 1.0] {
        let knobX = drawerRect.midX + CGFloat(dx) * plateW * 0.62
        let kr = CGRect(x: knobX - knobR, y: knobY - knobR, width: knobR*2, height: knobR*2)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: size*0.003), blur: size*0.01, color: CGColor(srgbRed: 0,green: 0,blue: 0,alpha: 0.5))
        if let grad = CGGradient(colorsSpace: cs, colors: [brassHi, brassLo] as CFArray, locations: [0, 1]) {
            ctx.saveGState()
            ctx.addEllipse(in: kr); ctx.clip()
            ctx.drawRadialGradient(grad,
                                   startCenter: CGPoint(x: knobX - knobR*0.3, y: knobY + knobR*0.3), startRadius: 0,
                                   endCenter: CGPoint(x: knobX, y: knobY), endRadius: knobR,
                                   options: [])
            ctx.restoreGState()
        }
        ctx.restoreGState()
        ctx.addEllipse(in: kr)
        ctx.setStrokeColor(brassLo); ctx.setLineWidth(size*0.003); ctx.strokePath()
    }

    ctx.restoreGState()

    guard let image = ctx.makeImage() else { fatalError("makeImage failed") }
    let rep = NSBitmapImageRep(cgImage: image)
    guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("PNG encode failed") }
    return png
}

// MARK: - Write

let fm = FileManager.default
let cwd = fm.currentDirectoryPath
let outDir = "\(cwd)/LeTiroir/Resources/Assets.xcassets/AppIcon.appiconset"
let outPath = "\(outDir)/icon-1024.png"
let data = renderIcon(pixelSize: 1024)
try! data.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath) (\(data.count) bytes)")
