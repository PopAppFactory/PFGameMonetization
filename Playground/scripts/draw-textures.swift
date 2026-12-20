// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

// Draws the playground's textures and app icon into Resources/Assets.xcassets, at @2x and @3x.
// Run from the repository root on a Mac: swift Playground/scripts/draw-textures.swift
// The output is committed; run it again only to change a texture.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Playground")
let catalog = root.appendingPathComponent("Resources/Assets.xcassets")

func colour(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
  CGColor(
    srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
    blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let cream = colour(0xFFF8EC)
let sand = colour(0xE9D9BC)
let orange = colour(0xFF8A3D)
let orangeDark = colour(0xD9652A)
let sky = colour(0x7CC4F2)
let skyDark = colour(0x4A97CC)
let leaf = colour(0x7CCB6B)
let leafDark = colour(0x4E9C42)
let berry = colour(0xE85D8C)
let ink = colour(0x3B3346)
let mist = colour(0xEDE7F2)

/// One PNG of `size` points at `scale`; `draw` works in points, y up.
func png(size: CGSize, scale: CGFloat, draw: (CGContext, CGRect) -> Void) -> Data {
  let width = Int(size.width * scale), height = Int(size.height * scale)
  let context = CGContext(
    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.scaleBy(x: scale, y: scale)
  draw(context, CGRect(origin: .zero, size: size))
  let data = NSMutableData()
  let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(destination, context.makeImage()!, nil)
  CGImageDestinationFinalize(destination)
  return data as Data
}

func write(_ data: Data, to url: URL) {
  try! FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  try! data.write(to: url)
}

func json(_ object: Any) -> Data {
  try! JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
}

/// An image set of `name` at @2x and @3x.
func texture(_ name: String, _ size: CGSize, draw: @escaping (CGContext, CGRect) -> Void) {
  let folder = catalog.appendingPathComponent("Textures/\(name).imageset")
  var images: [[String: String]] = [["idiom": "universal", "scale": "1x"]]
  for scale in [2, 3] {
    let file = "\(name)@\(scale)x.png"
    write(png(size: size, scale: CGFloat(scale), draw: draw), to: folder.appendingPathComponent(file))
    images.append(["idiom": "universal", "scale": "\(scale)x", "filename": file])
  }
  write(json(["images": images, "info": ["author": "xcode", "version": 1]]), to: folder.appendingPathComponent("Contents.json"))
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
  CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func fill(_ context: CGContext, _ path: CGPath, _ colour: CGColor) {
  context.addPath(path)
  context.setFillColor(colour)
  context.fillPath()
}

func stroke(_ context: CGContext, _ path: CGPath, _ colour: CGColor, _ width: CGFloat) {
  context.addPath(path)
  context.setStrokeColor(colour)
  context.setLineWidth(width)
  context.setLineCap(.round)
  context.strokePath()
}

/// A raised key: a darker base under a lighter face.
func raised(_ context: CGContext, _ rect: CGRect, radius: CGFloat, face: CGColor, base: CGColor, pressed: Bool) {
  let drop: CGFloat = pressed ? 1 : 4
  fill(context, rounded(rect, radius), base)
  fill(context, rounded(CGRect(x: rect.minX, y: rect.minY + drop, width: rect.width, height: rect.height - drop), radius), face)
}

func star(centre: CGPoint, outer: CGFloat, inner: CGFloat) -> CGPath {
  let path = CGMutablePath()
  for index in 0..<10 {
    let radius = index.isMultiple(of: 2) ? outer : inner
    let angle = CGFloat.pi / 2 + CGFloat(index) * .pi / 5
    let point = CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
    index == 0 ? path.move(to: point) : path.addLine(to: point)
  }
  path.closeSubpath()
  return path
}

// The card: a cream panel with a sand outline, stretched by its 28-point corners.
texture("card", CGSize(width: 72, height: 72)) { context, rect in
  fill(context, rounded(rect, 28), sand)
  fill(context, rounded(rect.insetBy(dx: 3, dy: 3), 25), cream)
}

for pressed in [false, true] {
  texture(pressed ? "button-pressed" : "button", CGSize(width: 64, height: 64)) { context, rect in
    raised(context, rect, radius: 18, face: pressed ? orangeDark : orange, base: orangeDark, pressed: pressed)
  }
  texture(pressed ? "close-pressed" : "close", CGSize(width: 56, height: 56)) { context, rect in
    let circle = rect.insetBy(dx: 6, dy: 6)
    context.addEllipse(in: circle)
    context.setFillColor(pressed ? sand : mist)
    context.fillPath()
    let cross = CGMutablePath()
    let inset: CGFloat = 20
    cross.move(to: CGPoint(x: inset, y: inset))
    cross.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.maxY - inset))
    cross.move(to: CGPoint(x: rect.maxX - inset, y: inset))
    cross.addLine(to: CGPoint(x: inset, y: rect.maxY - inset))
    stroke(context, cross, ink, 3.5)
  }
  texture(pressed ? "key-pressed" : "key", CGSize(width: 72, height: 72)) { context, rect in
    raised(context, rect, radius: 16, face: pressed ? sand : mist, base: sand, pressed: pressed)
  }
}

texture("tile", CGSize(width: 96, height: 96)) { context, rect in
  raised(context, rect, radius: 22, face: sky, base: skyDark, pressed: false)
}
texture("tile-done", CGSize(width: 96, height: 96)) { context, rect in
  raised(context, rect, radius: 22, face: leaf, base: leafDark, pressed: true)
}

// The art over the cards' titles: three tiles under a star.
texture("art", CGSize(width: 150, height: 104)) { context, rect in
  let side: CGFloat = 40
  for (index, face) in [sky, leaf, berry].enumerated() {
    let x = 15 + CGFloat(index) * 42
    raised(context, CGRect(x: x, y: 6, width: side, height: side), radius: 10, face: face, base: ink.copy(alpha: 0.25)!, pressed: false)
  }
  fill(context, star(centre: CGPoint(x: rect.midX, y: 74), outer: 28, inner: 12), orange)
}

texture("spinner", CGSize(width: 64, height: 64)) { context, rect in
  let path = CGMutablePath()
  path.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: 24, startAngle: 0, endAngle: .pi * 1.5, clockwise: false)
  stroke(context, path, cream, 7)
}

// The app icon: one 1024-pixel image, opaque.
let icon = png(size: CGSize(width: 1024, height: 1024), scale: 1) { context, rect in
  context.setFillColor(orange)
  context.fill(rect)
  let side: CGFloat = 250
  for (index, face) in [sky, leaf, berry].enumerated() {
    let x = 112 + CGFloat(index) * 275
    raised(context, CGRect(x: x, y: 170, width: side, height: side), radius: 60, face: face, base: orangeDark, pressed: false)
  }
  fill(context, star(centre: CGPoint(x: 512, y: 680), outer: 230, inner: 100), cream)
}
let iconFolder = catalog.appendingPathComponent("AppIcon.appiconset")
write(icon, to: iconFolder.appendingPathComponent("AppIcon.png"))
write(json([
  "images": [["filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"]],
  "info": ["author": "xcode", "version": 1],
]), to: iconFolder.appendingPathComponent("Contents.json"))
write(json(["info": ["author": "xcode", "version": 1]]), to: catalog.appendingPathComponent("Contents.json"))
write(json(["info": ["author": "xcode", "version": 1], "properties": ["provides-namespace": false]]),
      to: catalog.appendingPathComponent("Textures/Contents.json"))
print("Wrote \(catalog.path)")
