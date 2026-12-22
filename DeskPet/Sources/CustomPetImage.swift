import AppKit
import ImageIO

/// 自定义宠物图片：仅读取用户通过系统选图面板明确选择的文件，
/// 压缩为最长边不超过 1024px 的本地 PNG 后保存到应用数据目录。
enum CustomPetImageStore {
    static let maxPixelSize = 1024
    static let directoryName = "DeskPet"
    static let fileName = "custom-pet.png"

    static func defaultDirectoryURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        return base.appendingPathComponent(directoryName, isDirectory: true)
    }

    static func savedImageURL(in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent(fileName, isDirectory: false)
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
        let rep = NSBitmapImageRep(cgImage: cgImage)
        return rep.representation(using: .png, properties: [:])
    }

    /// 读取并复制选中的图片到应用数据目录；成功返回保存路径
    static func importImage(from sourceURL: URL, into directory: URL = defaultDirectoryURL()) -> URL? {
        guard let pngData = normalizedPNGData(from: sourceURL) else { return nil }
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = savedImageURL(in: directory)
            try pngData.write(to: destination, options: .atomic)
            return destination
        } catch {
            return nil
        }
    }

    static func loadSavedImage(in directory: URL = defaultDirectoryURL()) -> NSImage? {
        let url = savedImageURL(in: directory)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let image = NSImage(contentsOf: url), image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        return image
    }

    static func removeSavedImage(in directory: URL = defaultDirectoryURL()) {
        try? FileManager.default.removeItem(at: savedImageURL(in: directory))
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
