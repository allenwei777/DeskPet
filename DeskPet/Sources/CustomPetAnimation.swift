import AppKit
import ImageIO

/// 解析后的本地动图（GIF / APNG）：每一帧已经裁掉透明留白，图片与帧时长按顺序保存。
struct CustomPetAnimation {
    struct Frame {
        let image: NSImage
        let duration: TimeInterval
    }

    let frames: [Frame]

    var trimmedSize: CGSize {
        frames.first?.image.size ?? .zero
    }

    var totalDuration: TimeInterval {
        frames.reduce(0) { $0 + max($1.duration, CustomPetAnimationLoader.minimumFrameDelay) }
    }

    func frameIndex(at elapsed: TimeInterval) -> Int {
        guard !frames.isEmpty else { return 0 }
        let total = totalDuration
        guard total > 0 else { return 0 }
        var t = elapsed.truncatingRemainder(dividingBy: total)
        if t < 0 { t += total }
        for (index, frame) in frames.enumerated() {
            let duration = max(frame.duration, CustomPetAnimationLoader.minimumFrameDelay)
            if t < duration { return index }
            t -= duration
        }
        return frames.count - 1
    }

    func frame(at elapsed: TimeInterval) -> Frame {
        frames[frameIndex(at: elapsed)]
    }
}

/// 从用户主动选择的 GIF / APNG 文件解码动图；限制解码尺寸与帧数，避免大图拖慢桌面渲染。
enum CustomPetAnimationLoader {
    static let maxAnimatedPixelSize = 384
    static let maxFrames = 120
    static let minimumFrameDelay: TimeInterval = 0.02
    static let defaultFrameDelay: TimeInterval = 0.10
    static let maximumFrameDelay: TimeInterval = 2.0

    static func supportedExtension(for source: CGImageSource) -> String? {
        guard let type = CGImageSourceGetType(source) as String? else { return nil }
        if type.contains("gif") { return "gif" }
        if type.contains("png") { return "png" }
        return nil
    }

    /// 解码动图并计算所有帧的公共透明留白边界，裁成统一画布；失败（不是动图或无法解码）返回 nil。
    static func load(data: Data,
                     fileExtension: String,
                     maxPixelSize: Int = maxAnimatedPixelSize,
                     maxFrameCount: Int = maxFrames) -> CustomPetAnimation? {
        let ext = fileExtension.lowercased()
        guard ext == "gif" || ext == "png",
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }
        let totalFrames = CGImageSourceGetCount(source)
        guard totalFrames >= 2 else { return nil }
        let frameLimit = min(totalFrames, max(2, maxFrameCount))

        var decoded: [(image: CGImage, duration: TimeInterval)] = []
        decoded.reserveCapacity(frameLimit)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(maxPixelSize, 64),
            kCGImageSourceShouldCacheImmediately: true,
        ]
        for index in 0..<frameLimit {
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary) else {
                continue
            }
            decoded.append((cgImage, frameDelay(source: source, index: index, fileExtension: ext)))
        }
        guard decoded.count >= 2,
              let cropRect = unionAlphaBounds(of: decoded.map { $0.image }) else {
            return nil
        }

        var frames: [CustomPetAnimation.Frame] = []
        frames.reserveCapacity(decoded.count)
        for entry in decoded {
            guard let cropped = entry.image.cropping(to: cropRect) else { continue }
            let size = NSSize(width: cropped.width, height: cropped.height)
            let image = NSImage(cgImage: cropped, size: size)
            frames.append(CustomPetAnimation.Frame(image: image, duration: entry.duration))
        }
        guard frames.count >= 2 else { return nil }
        return CustomPetAnimation(frames: frames)
    }

    private static func frameDelay(source: CGImageSource, index: Int, fileExtension: String) -> TimeInterval {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        let dictionaryKey: CFString
        let unclampedKey: CFString
        let delayKey: CFString
        if fileExtension == "gif" {
            dictionaryKey = kCGImagePropertyGIFDictionary
            unclampedKey = kCGImagePropertyGIFUnclampedDelayTime
            delayKey = kCGImagePropertyGIFDelayTime
        } else {
            dictionaryKey = kCGImagePropertyPNGDictionary
            unclampedKey = kCGImagePropertyAPNGUnclampedDelayTime
            delayKey = kCGImagePropertyAPNGDelayTime
        }
        guard let dictionary = properties?[dictionaryKey] as? [CFString: Any] else {
            return defaultFrameDelay
        }
        let raw = (dictionary[unclampedKey] as? NSNumber)?.doubleValue
            ?? (dictionary[delayKey] as? NSNumber)?.doubleValue
            ?? defaultFrameDelay
        return min(max(raw, minimumFrameDelay), maximumFrameDelay)
    }

    /// 把所有帧的透明留白取并集后统一裁切，保证播放时画布不抖动、贴边时也不留下空隙。
    private static func unionAlphaBounds(of images: [CGImage], alphaThreshold: UInt8 = 8) -> CGRect? {
        var minX = Int.max, maxX = 0, minY = Int.max, maxY = 0
        var found = false
        for image in images {
            let width = image.width
            let height = image.height
            guard width > 0, height > 0 else { continue }
            var pixels = [UInt8](repeating: 0, count: width * height * 4)
            guard let context = CGContext(data: &pixels, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                                              | CGBitmapInfo.byteOrder32Big.rawValue) else {
                continue
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            for y in 0..<height {
                for x in 0..<width {
                    let alpha = pixels[(y * width + x) * 4 + 3]
                    guard alpha > alphaThreshold else { continue }
                    found = true
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard found else { return nil }
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }
}
