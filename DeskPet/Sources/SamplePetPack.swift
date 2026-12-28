import AppKit

/// 内置示例宠物包「团子 Mochi」的条目：5 张静态心情图 + 1 张挥爪弹跳 GIF（用于快乐心情展示动图）。
struct SamplePetPackEntry {
    let fileName: String
    let mood: Mood?
}

enum MochiSamplePack {
    static let directoryNames = ["SamplePacks/Mochi", "mochi"]

    static let entries: [SamplePetPackEntry] = [
        SamplePetPackEntry(fileName: "mochi-super-happy.png", mood: .superHappy),
        SamplePetPackEntry(fileName: "mochi-happy-bounce.gif", mood: .happy),
        SamplePetPackEntry(fileName: "mochi-calm.png", mood: .calm),
        SamplePetPackEntry(fileName: "mochi-sad.png", mood: .sad),
        SamplePetPackEntry(fileName: "mochi-very-sad.png", mood: .verySad),
        SamplePetPackEntry(fileName: "mochi-happy.png", mood: nil),
    ]

    /// 在 app bundle 里定位内置示例包目录（打包路径与回退构建路径都在此兼容）。
    static func bundledDirectory(bundle: Bundle = .main) -> URL? {
        guard let resourceURL = bundle.resourceURL else { return nil }
        for relative in directoryNames {
            let dir = resourceURL.appendingPathComponent(relative, isDirectory: true)
            if FileManager.default.fileExists(atPath: dir.appendingPathComponent("mochi-super-happy.png").path) {
                return dir
            }
        }
        return nil
    }

    /// 读取并解码示例包全部图片；任何一张无法解码时返回 nil，避免导入半套素材。
    static func load(from directory: URL? = bundledDirectory())
        -> [(entry: SamplePetPackEntry, imported: CustomPetImportedImage)]? {
        guard let directory = directory else { return nil }
        var loaded: [(entry: SamplePetPackEntry, imported: CustomPetImportedImage)] = []
        loaded.reserveCapacity(entries.count)
        for entry in entries {
            let url = directory.appendingPathComponent(entry.fileName)
            guard let imported = CustomPetImageStore.importImage(from: url) else { return nil }
            loaded.append((entry, imported))
        }
        return loaded
    }
}
