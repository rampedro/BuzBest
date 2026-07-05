import Foundation

/// A protocol defining the interface for a local LLM engine.
public protocol LLMEngine {
    /// Loads the model file at the given URL.
    /// - Parameter url: The file URL of the local model.
    func loadModel(at url: URL) async throws
    
    /// Generates text based on the given prompt.
    /// - Parameters:
    ///   - prompt: The input prompt string.
    ///   - maxTokens: The maximum number of tokens to generate.
    /// - Returns: The generated text.
    func generate(for prompt: String, maxTokens: Int) async throws -> String
    
    /// Indicates whether a model is loaded.
    var isLoaded: Bool { get }
}

/// A simple mock implementation of `LLMEngine` for testing and UI flow purposes.
///
/// Replace the internals with a real GGUF runtime integration (e.g., llama.cpp iOS build)
/// to handle actual model loading and inference.
public class MockGGUFEngine: LLMEngine {
    private var loadedURL: URL?
    
    public init() { }
    
    public var isLoaded: Bool {
        loadedURL != nil
    }
    
    public func loadModel(at url: URL) async throws {
        // In a real implementation, load and initialize the GGUF runtime with the model at `url`.
        self.loadedURL = url
    }
    
    public func generate(for prompt: String, maxTokens: Int) async throws -> String {
        guard let url = loadedURL else {
            throw NSError(domain: "MockGGUFEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: "Model not loaded"])
        }
        
        // Simulate a small delay to mimic processing time.
        try await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
        
        // Return a canned response that includes part of the prompt and the model filename.
        let modelName = url.lastPathComponent
        let previewPrompt = prompt.prefix(30)
        return "Mock response for prompt: '\(previewPrompt)...' using model '\(modelName)'"
    }
}
