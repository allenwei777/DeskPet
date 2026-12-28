import AppKit
import ImageIO

/// 图库中的一张自定义图片（静态 PNG 或 GIF/APNG 动图；均已规范化并裁掉透明留白）
struct CustomPetImageLibraryItem {
    let id: String
    let data: Data
    let image: NSImage
    let animation: CustomPetAnimation?
    let fileExtension: String

    init(id: String, data: Data, image: NSImage,
         animation: CustomPetAnimation? = nil, fileExtension: String = "png") {
        self.id = id
        self.data = data
        self.image = image
        self.animation = animation
        self.fileExtension = fileExtension
    }

    var isAnimated: Bool { animation != nil }
}

/// 导入结果：静态图片规范化为 PNG，GIF/APNG 动图保留原始编码并附带解码后的帧
struct CustomPetImportedImage {
    let data: Data
    let image: NSImage
    let animation: CustomPetAnimation?
    let fileExtension: String
}

/// 自定义图片图库及其情绪分配：items 为所有上传过的图片，assignments 为情绪 → item id
struct CustomPetImageLibrary {
    var items: [CustomPetImageLibraryItem]
    var assignments: [Mood: String]
}

/// 自定义宠物图片：仅读取用户通过系统选图面板明确选择的文件，
/// 图库保存在应用数据目录的 custom-images/ 下，情绪分配保存在 custom-images.json。
enum CustomPetImageStore {
    static let maxPixelSize = 1024
    static let directoryName = "DeskPet"
    static let legacyFileName = "custom-pet.png"
    static let libraryDirectoryName = "custom-images"
    static let manifestFileName = "custom-images.json"
    static let storedExtensions: Set<String> = ["png", "gif"]
    private static let legacyPerMoodPrefix = "custom-pet-"

    private struct Manifest: Codable {
        var assignments: [String: String]
        var order: [String]?
    }

    static func defaultDirectoryURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support", isDirectory: true)
        return base.appendingPathComponent(directoryName, isDirectory: true)
    }

    static func libraryDirectoryURL(in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent(libraryDirectoryName, isDirectory: true)
    }

    static func manifestURL(in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent(manifestFileName, isDirectory: false)
    }

    static func itemURL(id: String, in directory: URL = defaultDirectoryURL(),
                        fileExtension: String = "png") -> URL {
        let ext = storedExtensions.contains(fileExtension.lowercased()) ? fileExtension.lowercased() : "png"
        return libraryDirectoryURL(in: directory).appendingPathComponent("\(id).\(ext)", isDirectory: false)
    }

    static func isValidItemID(_ id: String) -> Bool {
        guard !id.isEmpty, id.count <= 80 else { return false }
        guard !id.contains("..") else { return false }
        return id.allSatisfy { ch in
            ch.isLetter || ch.isNumber || ch == "-" || ch == "_"
        }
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

    private static func mood(forFileKey key: String) -> Mood? {
        Mood.allCases.first { fileKey(for: $0) == key }
    }

    /// 旧版按情绪保存的文件名（v0.8 过渡格式），仅用于加载迁移与清理
    static func legacyPerMoodImageURL(for mood: Mood, in directory: URL = defaultDirectoryURL()) -> URL {
        directory.appendingPathComponent("\(legacyPerMoodPrefix)\(fileKey(for: mood)).png", isDirectory: false)
    }

    /// 旧版单图文件名；读取时作为全部情绪的兜底，保存新图库后移除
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

    /// 导入用户选中的图片：静态图走原有 PNG 规范化；GIF / APNG 动图保留原始文件字节并解码帧。
    static func importImage(from sourceURL: URL, maxPixelSize: Int = maxPixelSize) -> CustomPetImportedImage? {
        guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
              CGImageSourceGetCount(source) > 0 else {
            return nil
        }
        let frameCount = CGImageSourceGetCount(source)
        if frameCount > 1,
           let ext = CustomPetAnimationLoader.supportedExtension(for: source),
           let data = try? Data(contentsOf: sourceURL), !data.isEmpty,
           let animation = CustomPetAnimationLoader.load(data: data, fileExtension: ext),
           let firstFrame = animation.frames.first?.image {
            return CustomPetImportedImage(data: data, image: firstFrame,
                                          animation: animation, fileExtension: ext)
        }
        guard let data = normalizedPNGData(from: sourceURL, maxPixelSize: maxPixelSize),
              let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        return CustomPetImportedImage(data: data, image: image, animation: nil, fileExtension: "png")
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

    /// 读取图库和情绪分配；若尚无新图库，则把旧版单图 / 旧版按情绪文件迁移到内存图库中
    static func loadLibrary(in directory: URL = defaultDirectoryURL()) -> CustomPetImageLibrary {
        let fileManager = FileManager.default
        let manifestPath = manifestURL(in: directory)
        guard fileManager.fileExists(atPath: manifestPath.path) else {
            return loadLegacyLibrary(in: directory)
        }
        var manifest: Manifest?
        if let data = try? Data(contentsOf: manifestPath),
           let decoded = try? JSONDecoder().decode(Manifest.self, from: data) {
            manifest = decoded
        }

        let libDir = libraryDirectoryURL(in: directory)
        let urls = (try? fileManager.contentsOfDirectory(at: libDir, includingPropertiesForKeys: nil)) ?? []
        var itemsByID: [String: CustomPetImageLibraryItem] = [:]
        for url in urls {
            let ext = url.pathExtension.lowercased()
            guard storedExtensions.contains(ext) else { continue }
            let id = url.deletingPathExtension().lastPathComponent
            guard isValidItemID(id),
                  let data = try? Data(contentsOf: url), !data.isEmpty else {
                continue
            }
            if let animation = CustomPetAnimationLoader.load(data: data, fileExtension: ext),
               let firstFrame = animation.frames.first?.image {
                itemsByID[id] = CustomPetImageLibraryItem(id: id, data: data, image: firstFrame,
                                                          animation: animation, fileExtension: ext)
                continue
            }
            guard let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else {
                continue
            }
            itemsByID[id] = CustomPetImageLibraryItem(id: id, data: data, image: image, fileExtension: ext)
        }

        var orderedItems: [CustomPetImageLibraryItem] = []
        var seen = Set<String>()
        for id in manifest?.order ?? [] {
            if let item = itemsByID[id], !seen.contains(id) {
                orderedItems.append(item)
                seen.insert(id)
            }
        }
        for id in itemsByID.keys.sorted() where !seen.contains(id) {
            if let item = itemsByID[id] {
                orderedItems.append(item)
            }
        }

        let validIDs = Set(orderedItems.map { $0.id })
        var assignments: [Mood: String] = [:]
        if let manifest = manifest {
            for (key, id) in manifest.assignments {
                guard let mood = mood(forFileKey: key), validIDs.contains(id) else { continue }
                assignments[mood] = id
            }
        }
        return CustomPetImageLibrary(items: orderedItems, assignments: assignments)
    }

    private static func loadLegacyLibrary(in directory: URL) -> CustomPetImageLibrary {
        var items: [CustomPetImageLibraryItem] = []
        var assignments: [Mood: String] = [:]

        func addItem(data: Data) -> String? {
            guard let image = NSImage(data: data), image.size.width > 0, image.size.height > 0 else {
                return nil
            }
            if let existing = items.first(where: { $0.data == data }) {
                return existing.id
            }
            var index = items.count + 1
            var id = "legacy-\(index)"
            while items.contains(where: { $0.id == id }) {
                index += 1
                id = "legacy-\(index)"
            }
            items.append(CustomPetImageLibraryItem(id: id, data: data, image: image))
            return id
        }

        var foundPerMood = false
        for mood in Mood.allCases {
            let url = legacyPerMoodImageURL(for: mood, in: directory)
            if let data = try? Data(contentsOf: url), !data.isEmpty {
                foundPerMood = true
                if let id = addItem(data: data) {
                    assignments[mood] = id
                }
            }
        }
        if !foundPerMood {
            let legacyURL = legacyImageURL(in: directory)
            if let data = try? Data(contentsOf: legacyURL), !data.isEmpty,
               let id = addItem(data: data) {
                for mood in Mood.allCases { assignments[mood] = id }
            }
        }
        return CustomPetImageLibrary(items: items, assignments: assignments)
    }

    /// 保存图库与情绪分配；不在图库里的旧图片文件会被删除，旧版文件也会被清理
    @discardableResult
    static func saveLibrary(_ library: CustomPetImageLibrary, in directory: URL = defaultDirectoryURL()) -> Bool {
        let fileManager = FileManager.default
        do {
            let libDir = libraryDirectoryURL(in: directory)
            try fileManager.createDirectory(at: libDir, withIntermediateDirectories: true)

            var uniqueItems: [CustomPetImageLibraryItem] = []
            var validIDs = Set<String>()
            for item in library.items where isValidItemID(item.id) && !validIDs.contains(item.id) {
                uniqueItems.append(item)
                validIDs.insert(item.id)
            }

            let existingURLs = (try? fileManager.contentsOfDirectory(at: libDir, includingPropertiesForKeys: nil)) ?? []
            for url in existingURLs where storedExtensions.contains(url.pathExtension.lowercased()) {
                let id = url.deletingPathExtension().lastPathComponent
                if !validIDs.contains(id) {
                    try fileManager.removeItem(at: url)
                }
            }
            for item in uniqueItems {
                try item.data.write(to: itemURL(id: item.id, in: directory, fileExtension: item.fileExtension),
                                    options: .atomic)
            }

            var assignmentMap: [String: String] = [:]
            for mood in Mood.allCases {
                if let id = library.assignments[mood], validIDs.contains(id) {
                    assignmentMap[fileKey(for: mood)] = id
                }
            }
            let manifest = Manifest(assignments: assignmentMap, order: uniqueItems.map { $0.id })
            let manifestData = try JSONEncoder().encode(manifest)
            try manifestData.write(to: manifestURL(in: directory), options: .atomic)

            for mood in Mood.allCases {
                try? fileManager.removeItem(at: legacyPerMoodImageURL(for: mood, in: directory))
            }
            try? fileManager.removeItem(at: legacyImageURL(in: directory))
            return true
        } catch {
            return false
        }
    }

    /// 立即把新添加的图库图片写入磁盘；保留磁盘上已有的情绪分配与顺序，不删除任何旧文件。
    /// 用于「添加图片…」直接保存：无需按保存即可在新会话中看到新图，情绪分配仍由 saveLibrary 提交。
    @discardableResult
    static func addItems(_ newItems: [CustomPetImageLibraryItem],
                         in directory: URL = defaultDirectoryURL()) -> Bool {
        guard !newItems.isEmpty else { return true }
        let ids = newItems.map { $0.id }
        guard newItems.allSatisfy({ isValidItemID($0.id) }),
              Set(ids).count == ids.count else {
            return false
        }
        let fileManager = FileManager.default
        let manifestPath = manifestURL(in: directory)

        if let manifestData = try? Data(contentsOf: manifestPath),
           let existing = try? JSONDecoder().decode(Manifest.self, from: manifestData) {
            let libDir = libraryDirectoryURL(in: directory)
            let priorURLs = (try? fileManager.contentsOfDirectory(at: libDir, includingPropertiesForKeys: nil)) ?? []
            let priorIDs = priorURLs
                .filter { storedExtensions.contains($0.pathExtension.lowercased()) }
                .map { $0.deletingPathExtension().lastPathComponent }
                .filter { isValidItemID($0) }
            let priorIDSet = Set(priorIDs)
            guard ids.allSatisfy({ !priorIDSet.contains($0) }) else { return false }

            var order = (existing.order ?? []).filter { isValidItemID($0) }
            for id in priorIDs.sorted() where !order.contains(id) { order.append(id) }
            for id in ids where !order.contains(id) { order.append(id) }

            var writtenURLs: [URL] = []
            do {
                try fileManager.createDirectory(at: libDir, withIntermediateDirectories: true)
                for item in newItems {
                    let url = itemURL(id: item.id, in: directory, fileExtension: item.fileExtension)
                    try item.data.write(to: url, options: .atomic)
                    writtenURLs.append(url)
                }
                let manifest = Manifest(assignments: existing.assignments, order: order)
                let encoded = try JSONEncoder().encode(manifest)
                try encoded.write(to: manifestPath, options: .atomic)
                return true
            } catch {
                // 任一步失败都撤销本次已写入的新图片，旧清单保持原样
                for url in writtenURLs { try? fileManager.removeItem(at: url) }
                return false
            }
        }

        // 尚无新清单（例如旧版单图 / 按情绪图片）：先将旧图库迁移并合并新图片，再写清单
        let base = loadLibrary(in: directory)
        var combined = base.items
        combined.append(contentsOf: newItems)
        return saveLibrary(CustomPetImageLibrary(items: combined, assignments: base.assignments), in: directory)
    }

    /// 按当前情绪分配加载图片（供 PetView 使用）
    static func loadSavedImages(in directory: URL = defaultDirectoryURL()) -> [Mood: NSImage] {
        let library = loadLibrary(in: directory)
        var imagesByID: [String: NSImage] = [:]
        for item in library.items {
            imagesByID[item.id] = item.image
        }
        var result: [Mood: NSImage] = [:]
        for (mood, id) in library.assignments {
            if let image = imagesByID[id] {
                result[mood] = image
            }
        }
        return result
    }

    /// 同时返回各情绪的首帧图片与动图（供 PetView 绘制使用；静态图只出现在 images 中）
    static func loadSavedAssets(in directory: URL = defaultDirectoryURL())
        -> (images: [Mood: NSImage], animations: [Mood: CustomPetAnimation]) {
        let library = loadLibrary(in: directory)
        var imagesByID: [String: NSImage] = [:]
        var animationsByID: [String: CustomPetAnimation] = [:]
        for item in library.items {
            imagesByID[item.id] = item.image
            if let animation = item.animation {
                animationsByID[item.id] = animation
            }
        }
        var images: [Mood: NSImage] = [:]
        var animations: [Mood: CustomPetAnimation] = [:]
        for (mood, id) in library.assignments {
            if let image = imagesByID[id] { images[mood] = image }
            if let animation = animationsByID[id] { animations[mood] = animation }
        }
        return (images, animations)
    }

    static func removeAllSavedImages(in directory: URL = defaultDirectoryURL()) {
        let fileManager = FileManager.default
        try? fileManager.removeItem(at: libraryDirectoryURL(in: directory))
        try? fileManager.removeItem(at: manifestURL(in: directory))
        for mood in Mood.allCases {
            try? fileManager.removeItem(at: legacyPerMoodImageURL(for: mood, in: directory))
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
