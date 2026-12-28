#!/usr/bin/env swift
import AppKit

// 生成 DMG 安装窗口背景图（packaging/dmg-background.png），随脚本可复现。
let W = 600, H = 400
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor(calibratedRed: 1.0, green: 0.973, blue: 0.945, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: W, height: H).fill()
NSColor(calibratedRed: 1.0, green: 0.90, blue: 0.86, alpha: 0.7).setFill()
NSBezierPath(ovalIn: NSRect(x: -120, y: -150, width: 420, height: 420)).fill()
NSColor(calibratedRed: 1.0, green: 0.92, blue: 0.78, alpha: 0.6).setFill()
NSBezierPath(ovalIn: NSRect(x: 360, y: 210, width: 320, height: 320)).fill()

// 中间拖拽箭头（左图标 → 右 Applications）
let arrow = NSBezierPath()
arrow.move(to: NSPoint(x: 235, y: 190))
arrow.line(to: NSPoint(x: 365, y: 190))
arrow.lineWidth = 5
arrow.lineCapStyle = .round
let dash: [CGFloat] = [4, 10]
arrow.setLineDash(dash, count: dash.count, phase: 0)
NSColor(calibratedRed: 0.80, green: 0.62, blue: 0.55, alpha: 0.8).setStroke()
arrow.stroke()
let head = NSBezierPath()
head.move(to: NSPoint(x: 352, y: 204))
head.line(to: NSPoint(x: 374, y: 190))
head.line(to: NSPoint(x: 352, y: 176))
head.lineWidth = 5
head.lineCapStyle = .round
head.lineJoinStyle = .round
NSColor(calibratedRed: 0.80, green: 0.62, blue: 0.55, alpha: 0.9).setStroke()
head.stroke()

let title = NSMutableParagraphStyle(); title.alignment = .center
let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 30, weight: .bold),
    .foregroundColor: NSColor(calibratedRed: 0.42, green: 0.28, blue: 0.23, alpha: 1),
    .paragraphStyle: title,
]
NSAttributedString(string: "DeskPet", attributes: titleAttrs).draw(in: NSRect(x: 0, y: 322, width: W, height: 42))
let subAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 14, weight: .medium),
    .foregroundColor: NSColor(calibratedRed: 0.56, green: 0.43, blue: 0.37, alpha: 1),
    .paragraphStyle: title,
]
NSAttributedString(string: "把 DeskPet 拖到 Applications 文件夹即可安装", attributes: subAttrs).draw(in: NSRect(x: 0, y: 60, width: W, height: 24))
NSGraphicsContext.restoreGraphicsState()
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "packaging/dmg-background.png"), options: .atomic)
print("generated packaging/dmg-background.png")
