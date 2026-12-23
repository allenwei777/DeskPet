import AppKit
import ImageIO

/// 自定义宠物图片：仅读取用户通过系统选图面板明确选择的文件，
/// 按情绪保存为最长边不超过 1024px 的本地 PNG 到应用数据目录。
enum CustomPetImageStore {
    static let maxPixelSize = 1024
    static let directoryName = "DeskPet"
    /// 旧版单图文件名；读取时作为全部情绪的兜底，保存新多图配置后移除
    static let legacyFileName = "custom-pet.png"
    private static let perMoodPrefix = "custom-pet-"

    static func defaultDirectoryURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        return base.appendingPathComponent(directoryName, isDirectory: true)
    }

    private static func fileKey(for mood: Mood) -> String {
        switch mood {
        case .verySad: return "verySad"
        case .sad: return "sad"
        case .calm: return "calm"
        case .happy: return "happy"
        case .superHappy: return "superHappy"
        }
    }

    static func savedImageURL(for mood: Mood, in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent("\(perMoodPrefix)\(fileKey(for: mood)).png", isDirectory: false)
    }

    static func legacyImageURL(in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent(legacyFileName, isDirectory: false)
    }

    /// 把用户选中的任意系统可解码图片规范化为本地 PNG；失败时返回 nil 且不覆盖旧图
    static func normalizedPNGData(from sourceURL: URL, maxPixelSize: Int = maxPixelSize) -> Data? {
        guard maxPixelSize > 0,
              let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
              CGImageSourceGetCount(source) > 0 else {
            return nil
        }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let pixelWidth = (properties?[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue ?? 0
        let pixelHeight = (properties?[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue ?? 0
        let longestSide = max(pixelWidth, pixelHeight)
        let limit = longestSide > 0 ? min(maxPixelSize, longestSide) : maxPixelSize
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: limit,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        guard let trimmed = trimmedTransparentMargins(of: cgImage) else { return nil }
        let rep = NSBitmapImageRep(cgImage: trimmed)
        return rep.representation(using: .png, properties: [:])
    }

    /// 去掉图片四周的透明留白，让主体真正填满输出画布；
    /// 否则宠物贴边时，图片自带的透明边距会变成屏幕边缘的额外空隙
    static func trimmedTransparentMargins(of image: CGImage, alphaThreshold: UInt8 = 8) -> CGImage? {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &pixels, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else {
            return nil
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        var minX = width, maxX = 0, minY = height, maxY = 0
        var found = false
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
        guard found else { return nil }
        let rect = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        return image.cropping(to: rect)
    }

    /// 读取已保存的自定义图片数据；若只有旧版单图，则映射到全部五种情绪
    static func loadSavedPNGData(in directory: URL = defaultDirectoryURL()) -> [Mood: Data] {
        var result: [Mood: Data] = [:]
        for mood in Mood.allCases {
            let url = savedImageURL(for: mood, in: directory)
            if let data = try? Data(contentsOf: url), !data.isEmpty {
                result[mood] = data
            }
        }
        if result.isEmpty {
            let legacyURL = legacyImageURL(in: directory)
            if let data = try? Data(contentsOf: legacyURL), !data.isEmpty {
                for mood in Mood.allCases { result[mood] = data }
            }
        }
        return result
    }

    /// 保存一组情绪图片；传 nil / 省略的情绪会删除对应旧图，旧版单图也会被清理
    @discardableResult
    static func savePNGData(_ images: [Mood: Data], in directory: URL = defaultDirectoryURL()) -> Bool {
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            for mood in Mood.allCases {
                let url = savedImageURL(for: mood, in: directory)
                if let data = images[mood] {
                    try data.write(to: url, options: .atomic)
                } else if fileManager.fileExists(atPath: url.path) {
                    try fileManager.removeItem(at: url)
                }
            }
            let legacyURL = legacyImageURL(in: directory)
            if fileManager.fileExists(atPath: legacyURL.path) {
                try fileManager.removeItem(at: legacyURL)
            }
            return true
        } catch {
            return false
        }
    }

    static func loadSavedImages(in directory: URL = defaultDirectoryURL()) -> [Mood: NSImage] {
        var result: [Mood: NSImage] = [:]
        for (mood, data) in loadSavedPNGData(in: directory) {
            if let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 {
                result[mood] = image
            }
        }
        return result
    }

    static func removeAllSavedImages(in directory: URL = defaultDirectoryURL()) {
        let fileManager = FileManager.default
        for mood in Mood.allCases {
            try? fileManager.removeItem(at: savedImageURL(for: mood, in: directory))
        }
        try? fileManager.removeItem(at: legacyImageURL(in: directory))
    }
}
/// 自定义图片在 200×200 设计画布内的等比适配几何（纯逻辑，便于单测）
enum CustomPetImageFit {
    /// 在给定绘制区域内等比缩放并水平居中、底部对齐
    static func rect(sourceSize: CGSize, in bounds: CGRect) -> CGRect {
        guard sourceSize.width > 0, sourceSize.height > 0,
              bounds.width > 0, bounds.height > 0 else {
            return .zero
        }
        let scale = min(bounds.width / sourceSize.width, bounds.height / sourceSize.height)
        let width = sourceSize.width * scale
        let height = sourceSize.height * scale
        return CGRect(x: bounds.midX - width / 2, y: bounds.minY, width: width, height: height)
    }
}
