#!/usr/bin/env swift
import AppKit
import ImageIO
import UniformTypeIdentifiers

// 生成 DeskPet 官方示例宠物包「团子 Mochi」：五张原创静态表情 PNG + 一张原创动图 GIF + 合成展示图。
// 用法：swift scripts/generate-mochi-sample.swift
// 所有素材由本脚本原创绘制，随 DeskPet 项目按 MIT 许可发布，不含任何第三方角色形象。

let repoRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let packDir = repoRoot.appendingPathComponent("docs/sample-packs/mochi", isDirectory: true)
let assetsDir = repoRoot.appendingPathComponent("docs/assets", isDirectory: true)
try FileManager.default.createDirectory(at: packDir, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: assetsDir, withIntermediateDirectories: true)

let fur = NSColor(calibratedRed: 1.00, green: 0.94, blue: 0.85, alpha: 1)
let furLight = NSColor(calibratedRed: 1.00, green: 0.98, blue: 0.94, alpha: 1)
let outline = NSColor(calibratedRed: 0.43, green: 0.29, blue: 0.24, alpha: 1)
let earInner = NSColor(calibratedRed: 1.00, green: 0.71, blue: 0.78, alpha: 1)
let blushColor = NSColor(calibratedRed: 1.00, green: 0.62, blue: 0.70, alpha: 1)
let noseColor = NSColor(calibratedRed: 0.94, green: 0.48, blue: 0.56, alpha: 1)
let tearColor = NSColor(calibratedRed: 0.42, green: 0.72, blue: 1.00, alpha: 1)
let heartColor = NSColor(calibratedRed: 1.00, green: 0.47, blue: 0.60, alpha: 1)
let mouthInk = NSColor(calibratedRed: 0.30, green: 0.20, blue: 0.17, alpha: 1)

func makeRep(_ size: Int) -> NSBitmapImageRep {
    NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
}

func stroke(_ path: NSBezierPath, _ color: NSColor, width: CGFloat, fill: NSColor? = nil) {
    if let fill { fill.setFill(); path.fill() }
    color.setStroke()
    path.lineWidth = width
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    path.stroke()
}

func drawMood(_ mood: String, bounce: CGFloat = 0, wave: CGFloat = 0) -> NSImage {
    let rep = makeRep(512)
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    context.cgContext.clear(CGRect(x: 0, y: 0, width: 512, height: 512))

    context.cgContext.translateBy(x: 0, y: bounce)

    // 尾巴
    let tail = NSBezierPath()
    tail.move(to: NSPoint(x: 354, y: 174))
    tail.curve(to: NSPoint(x: 442, y: 252), controlPoint1: NSPoint(x: 414, y: 162),
               controlPoint2: NSPoint(x: 452, y: 192))
    stroke(tail, outline, width: 34)
    stroke(tail, fur, width: 24)

    // 双脚
    for x: CGFloat in [164, 286] {
        let foot = NSBezierPath(ovalIn: NSRect(x: x, y: 78, width: 62, height: 42))
        stroke(foot, outline, width: 9, fill: fur)
    }

    // 耳朵
    func ear(points: [NSPoint], inner: [NSPoint]) {
        let p = NSBezierPath()
        p.move(to: points[0]); p.line(to: points[1]); p.line(to: points[2]); p.close()
        stroke(p, outline, width: 9, fill: fur)
        let ip = NSBezierPath()
        ip.move(to: inner[0]); ip.line(to: inner[1]); ip.line(to: inner[2]); ip.close()
        earInner.setFill(); ip.fill()
    }
    ear(points: [NSPoint(x: 146, y: 316), NSPoint(x: 168, y: 424), NSPoint(x: 242, y: 350)],
        inner: [NSPoint(x: 170, y: 336), NSPoint(x: 180, y: 394), NSPoint(x: 220, y: 348)])
    ear(points: [NSPoint(x: 366, y: 316), NSPoint(x: 344, y: 424), NSPoint(x: 270, y: 350)],
        inner: [NSPoint(x: 342, y: 336), NSPoint(x: 332, y: 394), NSPoint(x: 292, y: 348)])

    // 身体
    let body = NSBezierPath(roundedRect: NSRect(x: 122, y: 96, width: 268, height: 252),
                            xRadius: 128, yRadius: 128)
    stroke(body, outline, width: 10, fill: fur)

    // 肚皮
    let belly = NSBezierPath(ovalIn: NSRect(x: 206, y: 92, width: 100, height: 112))
    furLight.withAlphaComponent(0.9).setFill()
    belly.fill()

    // 苹果小围兜（原创装饰）
    let bib = NSBezierPath(roundedRect: NSRect(x: 220, y: 100, width: 72, height: 46), xRadius: 18, yRadius: 18)
    NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.69, alpha: 1).setFill(); bib.fill()
    // 前爪
    let leftPaw = NSBezierPath(roundedRect: NSRect(x: 120, y: 188, width: 38, height: 58), xRadius: 18, yRadius: 18)
    stroke(leftPaw, outline, width: 8, fill: fur)
    let rightPaw: NSBezierPath
    if wave > 0.01 {
        let p = NSBezierPath(roundedRect: NSRect(x: -19, y: -29, width: 38, height: 58), xRadius: 18, yRadius: 18)
        let transform = NSAffineTransform()
        transform.translateX(by: 354, yBy: 214)
        transform.rotate(byDegrees: -36 * wave)
        p.transform(using: transform as AffineTransform)
        rightPaw = p
    } else {
        rightPaw = NSBezierPath(roundedRect: NSRect(x: 354, y: 188, width: 38, height: 58), xRadius: 18, yRadius: 18)
    }
    stroke(rightPaw, outline, width: 8, fill: fur)

    // 腮红
    let blushAlpha: CGFloat = mood == "verySad" ? 0.0 : (mood == "sad" ? 0.25 : (mood == "calm" ? 0.45 : 0.75))
    blushColor.withAlphaComponent(blushAlpha).setFill()
    NSBezierPath(ovalIn: NSRect(x: 176, y: 206, width: 42, height: 24)).fill()
    NSBezierPath(ovalIn: NSRect(x: 294, y: 206, width: 42, height: 24)).fill()

    let cx: CGFloat = 256
    let eyeY: CGFloat = 248
    switch mood {
    case "superHappy":
        for sx: CGFloat in [-50, 50] {
            let arc = NSBezierPath()
            arc.move(to: NSPoint(x: cx + sx - 22, y: eyeY - 6))
            arc.curve(to: NSPoint(x: cx + sx + 22, y: eyeY - 6),
                      controlPoint1: NSPoint(x: cx + sx - 12, y: eyeY + 20),
                      controlPoint2: NSPoint(x: cx + sx + 12, y: eyeY + 20))
            stroke(arc, mouthInk, width: 12)
        }
        let mouth = NSBezierPath()
        mouth.move(to: NSPoint(x: cx - 28, y: 202))
        mouth.curve(to: NSPoint(x: cx + 28, y: 202),
                    controlPoint1: NSPoint(x: cx - 14, y: 164), controlPoint2: NSPoint(x: cx + 14, y: 164))
        mouth.close()
        mouthInk.setFill(); mouth.fill()
        NSColor(calibratedRed: 1.0, green: 0.55, blue: 0.63, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: cx - 15, y: 176, width: 30, height: 16)).fill()
        for p in [NSPoint(x: 118, y: 358), NSPoint(x: 388, y: 366)] {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 54, weight: .bold),
                .foregroundColor: heartColor,
            ]
            NSAttributedString(string: "♥", attributes: attrs).draw(at: p)
        }
    case "happy":
        for sx: CGFloat in [-50, 50] {
            let eye = NSBezierPath(ovalIn: NSRect(x: cx + sx - 15, y: eyeY - 23, width: 30, height: 46))
            mouthInk.setFill(); eye.fill()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: cx + sx - 7, y: eyeY + 3, width: 12, height: 12)).fill()
        }
        let mouth = NSBezierPath()
        mouth.move(to: NSPoint(x: cx - 30, y: 210))
        mouth.curve(to: NSPoint(x: cx, y: 198), controlPoint1: NSPoint(x: cx - 14, y: 190), controlPoint2: NSPoint(x: cx - 4, y: 190))
        mouth.curve(to: NSPoint(x: cx + 30, y: 210), controlPoint1: NSPoint(x: cx + 4, y: 190), controlPoint2: NSPoint(x: cx + 14, y: 190))
        stroke(mouth, mouthInk, width: 10)
    case "calm":
        for sx: CGFloat in [-50, 50] {
            let eye = NSBezierPath(ovalIn: NSRect(x: cx + sx - 13, y: eyeY - 18, width: 26, height: 36))
            mouthInk.setFill(); eye.fill()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: cx + sx - 5, y: eyeY + 2, width: 9, height: 9)).fill()
        }
        let mouth = NSBezierPath()
        mouth.move(to: NSPoint(x: cx - 16, y: 198))
        mouth.curve(to: NSPoint(x: cx + 16, y: 198),
                    controlPoint1: NSPoint(x: cx - 6, y: 186), controlPoint2: NSPoint(x: cx + 6, y: 186))
        stroke(mouth, mouthInk, width: 9)
    case "sad":
        for sx: CGFloat in [-50, 50] {
            let eye = NSBezierPath(ovalIn: NSRect(x: cx + sx - 14, y: eyeY - 21, width: 28, height: 42))
            mouthInk.setFill(); eye.fill()
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: cx + sx - 5, y: eyeY - 2, width: 10, height: 10)).fill()
            let brow = NSBezierPath()
            brow.move(to: NSPoint(x: cx + sx - 24, y: eyeY + 30))
            brow.line(to: NSPoint(x: cx + sx + 22, y: eyeY + 22))
            stroke(brow, mouthInk, width: 8)
        }
        let mouth = NSBezierPath()
        mouth.move(to: NSPoint(x: cx - 22, y: 190))
        mouth.curve(to: NSPoint(x: cx + 22, y: 190),
                    controlPoint1: NSPoint(x: cx - 10, y: 208), controlPoint2: NSPoint(x: cx + 10, y: 208))
        stroke(mouth, mouthInk, width: 9)
        drawTear(at: NSPoint(x: cx - 68, y: 218), radius: 12)
    case "verySad":
        for sx: CGFloat in [-50, 50] {
            let arc = NSBezierPath()
            arc.move(to: NSPoint(x: cx + sx - 22, y: eyeY + 4))
            arc.curve(to: NSPoint(x: cx + sx + 22, y: eyeY + 4),
                      controlPoint1: NSPoint(x: cx + sx - 12, y: eyeY - 16),
                      controlPoint2: NSPoint(x: cx + sx + 12, y: eyeY - 16))
            stroke(arc, mouthInk, width: 10)
            drawTear(at: NSPoint(x: cx + sx, y: eyeY - 28), radius: 12)
        }
        let mouth = NSBezierPath()
        mouth.move(to: NSPoint(x: cx - 24, y: 178))
        mouth.curve(to: NSPoint(x: cx + 24, y: 178),
                    controlPoint1: NSPoint(x: cx - 12, y: 206), controlPoint2: NSPoint(x: cx + 12, y: 206))
        stroke(mouth, mouthInk, width: 10)
    default:
        break
    }

    // 鼻子
    let nose = NSBezierPath()
    nose.move(to: NSPoint(x: cx - 10, y: 226))
    nose.line(to: NSPoint(x: cx + 10, y: 226))
    nose.line(to: NSPoint(x: cx, y: 212))
    nose.close()
    noseColor.setFill(); nose.fill()

    NSGraphicsContext.restoreGraphicsState()
    return NSImage(cgImage: rep.cgImage!, size: NSSize(width: 512, height: 512))
}

func drawTear(at point: NSPoint, radius: CGFloat) {
    let p = NSBezierPath()
    p.move(to: NSPoint(x: point.x, y: point.y + radius * 1.6))
    p.curve(to: NSPoint(x: point.x - radius, y: point.y - radius * 0.3),
            controlPoint1: NSPoint(x: point.x - radius * 0.4, y: point.y + radius * 0.4),
            controlPoint2: NSPoint(x: point.x - radius, y: point.y + radius * 0.2))
    p.curve(to: NSPoint(x: point.x, y: point.y - radius * 1.6),
            controlPoint1: NSPoint(x: point.x - radius, y: point.y - radius * 1.1),
            controlPoint2: NSPoint(x: point.x + radius, y: point.y - radius * 1.1))
    p.curve(to: NSPoint(x: point.x + radius, y: point.y - radius * 0.3),
            controlPoint1: NSPoint(x: point.x, y: point.y - radius * 1.1),
            controlPoint2: NSPoint(x: point.x + radius, y: point.y - radius * 0.3))
    p.curve(to: NSPoint(x: point.x, y: point.y + radius * 1.6),
            controlPoint1: NSPoint(x: point.x + radius, y: point.y + radius * 0.2),
            controlPoint2: NSPoint(x: point.x + radius * 0.4, y: point.y + radius * 0.4))
    p.close()
    tearColor.setFill(); p.fill()
    NSColor.white.withAlphaComponent(0.65).setFill()
    NSBezierPath(ovalIn: NSRect(x: point.x - radius * 0.38, y: point.y + radius * 0.1, width: radius * 0.35, height: radius * 0.55)).fill()
}

func pngData(_ image: NSImage) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 512, pixelsHigh: 512,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: 512, height: 512), from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let moods: [(key: String, file: String, label: String)] = [
    ("superHappy", "mochi-super-happy.png", "超级快乐"),
    ("happy", "mochi-happy.png", "快乐"),
    ("calm", "mochi-calm.png", "平和"),
    ("sad", "mochi-sad.png", "悲伤"),
    ("verySad", "mochi-very-sad.png", "非常悲伤"),
]
var rendered: [String: NSImage] = [:]
for mood in moods {
    let image = drawMood(mood.key)
    rendered[mood.key] = image
    try pngData(image).write(to: packDir.appendingPathComponent(mood.file), options: .atomic)
}

// 8 帧原创动图：快乐表情轻轻弹跳 + 挥爪
let gifData = NSMutableData()
let gifDest = CGImageDestinationCreateWithData(gifData, UTType.gif.identifier as CFString, 8, nil)!
let gifOptions: [CFString: Any] = [
    kCGImagePropertyGIFDictionary: [
        kCGImagePropertyGIFDelayTime: 0.11,
        kCGImagePropertyGIFUnclampedDelayTime: 0.11,
        kCGImagePropertyGIFLoopCount: 0,
    ],
]
for frameIndex in 0..<8 {
    let phase = CGFloat(frameIndex) / 8 * .pi * 2
    let bounce = max(0, sin(phase)) * 18
    let wave = max(0, sin(phase * 2))
    let image = drawMood("happy", bounce: bounce, wave: wave)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 192, pixelsHigh: 192,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.cgContext.clear(CGRect(x: 0, y: 0, width: 192, height: 192))
    image.draw(in: NSRect(x: 0, y: 0, width: 192, height: 192), from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
    let cg = rep.cgImage!
    CGImageDestinationAddImage(gifDest, cg, gifOptions as CFDictionary)
}
guard CGImageDestinationFinalize(gifDest) else { fatalError("failed to write sample GIF") }
try (gifData as Data).write(to: packDir.appendingPathComponent("mochi-happy-bounce.gif"), options: .atomic)

// 合成展示图（官网展示用）
let showcase = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1600, pixelsHigh: 560,
                                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: showcase)
NSColor(calibratedRed: 1.0, green: 0.976, blue: 0.949, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: 1600, height: 560).fill()
for (index, mood) in moods.enumerated() {
    let cardRect = NSRect(x: 40 + CGFloat(index) * 310, y: 70, width: 282, height: 438)
    let card = NSBezierPath(roundedRect: cardRect, xRadius: 28, yRadius: 28)
    NSColor.white.setFill(); card.fill()
    NSColor(calibratedWhite: 0.9, alpha: 1).setStroke(); card.lineWidth = 2; card.stroke()
    let imageRect = NSRect(x: cardRect.minX + 20, y: cardRect.minY + 100, width: 242, height: 242)
    if let image = rendered[mood.key] {
        image.draw(in: imageRect, from: .zero, operation: .sourceOver, fraction: 1)
    }
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 26, weight: .semibold),
        .foregroundColor: NSColor(calibratedRed: 0.32, green: 0.22, blue: 0.19, alpha: 1),
        .paragraphStyle: style,
    ]
    NSAttributedString(string: mood.label, attributes: attrs).draw(
        in: NSRect(x: cardRect.minX + 10, y: cardRect.minY + 42, width: cardRect.width - 20, height: 36)
    )
    if index == 1 {
        let badge = NSRect(x: cardRect.maxX - 82, y: cardRect.maxY - 50, width: 58, height: 28)
        NSColor(calibratedRed: 1.0, green: 0.43, blue: 0.56, alpha: 1).setFill()
        NSBezierPath(roundedRect: badge, xRadius: 14, yRadius: 14).fill()
        let badgeAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 15, weight: .bold),
            .foregroundColor: NSColor.white,
        ]
        NSAttributedString(string: "GIF", attributes: badgeAttrs).draw(at: NSPoint(x: badge.minX + 15, y: badge.minY + 5))
    }
}
let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 22, weight: .semibold),
    .foregroundColor: NSColor(calibratedRed: 0.48, green: 0.35, blue: 0.29, alpha: 1),
]
NSAttributedString(string: "DeskPet 官方示例宠物包 · 团子 Mochi（五心情 + 挥爪动图）", attributes: titleAttrs)
    .draw(at: NSPoint(x: 40, y: 26))
NSGraphicsContext.restoreGraphicsState()
try showcase.representation(using: .png, properties: [:])!.write(to: assetsDir.appendingPathComponent("sample-pack.png"), options: .atomic)

let packReadme = """
# 团子 Mochi · DeskPet 官方示例宠物包

一组原创的桌面宠物图片，用来体验 DeskPet 的「自定义图片」功能。所有素材由 `scripts/generate-mochi-sample.swift` 绘制，随 DeskPet 项目按 MIT 许可提供，不含任何第三方角色形象。

## 文件

- `mochi-super-happy.png` — 超级快乐
- `mochi-happy.png` — 快乐
- `mochi-calm.png` — 平和
- `mochi-sad.png` — 悲伤
- `mochi-very-sad.png` — 非常悲伤
- `mochi-happy-bounce.gif` — 挥爪弹跳动图（可分配给任意一种心情）

## 使用方法

1. 打开 DeskPet → 右键 → **设置…**（⌘,）→ 左侧 **自定义图片**。
2. 点 **添加图片…**，一次选中五张 PNG 和 GIF 动图；新添加的图片会立即保存到图库。
3. 在上方五个心情预览卡片中选中一个心情，然后左键点击下方图库里对应的图片；也可以右键图库图片直接设为任意心情。
4. 给想用动图的心情分配 `mochi-happy-bounce.gif`，点 **保存更改** 生效。动图会按帧时长持续播放，图库中带 **GIF** 徽标；开启系统「减弱动态效果」时冻结在第一帧。
5. 想恢复内置猫咪：点 **恢复默认猫咪**。

所有图片只保存在本机 `~/Library/Application Support/DeskPet/custom-images/`，不上传、不联网。你可以修改这些图片或用自己的画替换，也欢迎基于它们做新的宠物包。
"""
try packReadme.write(to: packDir.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
print("Generated Mochi sample pack at \(packDir.path)")
