import Foundation

@MainActor
final class ModelManager {
    static let shared = ModelManager()
    private init() {}

    private let fileManager = FileManager.default

    var modelsDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Models", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func listLocalModels() -> [URL] {
        let dir = modelsDirectory
        let contents = (try? fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return contents.filter { $0.pathExtension.lowercased() == "gguf" }
    }

    func downloadModel(from remoteURL: URL, fileName: String? = nil, progress: ((Double) -> Void)? = nil) async throws -> URL {
        let destName: String = fileName?.isEmpty == false ? sanitizeFileName(fileName!) : sanitizeFileName(remoteURL.lastPathComponent)
        let destination = modelsDirectory.appendingPathComponent(destName)

        // If file already exists, return it immediately
        if fileManager.fileExists(atPath: destination.path) {
            progress?(1.0)
            return destination
        }

        // Use URLSession downloadTask to a temp URL, then move
        let (tempURL, response) = try await URLSession.shared.download(from: remoteURL)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw NSError(domain: "ModelManager", code: 2, userInfo: [NSLocalizedDescriptionKey: "Download failed with status \((response as? HTTPURLResponse)?.statusCode ?? -1)"])
        }

        // Move downloaded file to destination
        // Remove any existing partial file
        _ = try? fileManager.removeItem(at: destination)
        try fileManager.moveItem(at: tempURL, to: destination)
        progress?(1.0)
        return destination
    }

    private func sanitizeFileName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "_")
        return cleaned
    }
}

// Note: If you need live progress updates, consider using URLSession delegate-based downloads.
