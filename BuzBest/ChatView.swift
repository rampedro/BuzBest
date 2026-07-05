import SwiftUI

struct ChatView: View {
    @State private var modelURLString: String = ""
    @State private var isDownloading: Bool = false
    @State private var downloadProgress: Double = 0
    @State private var status: String = ""
    @State private var selectedModel: URL? = nil
    @State private var prompt: String = ""
    @State private var response: String = ""
    @State private var isLoadingModel: Bool = false
    @State private var isGenerating: Bool = false

    // Use the protocol type. The mock engine is supplied here for now.
    @State private var engine: LLMEngine = MockGGUFEngine()

    var body: some View {
        Form {
            Section("Model download") {
                TextField("Hugging Face GGUF URL", text: $modelURLString)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                HStack {
                    Button(action: startDownload) {
                        Label("Download", systemImage: "arrow.down.circle")
                    }
                    .disabled(isDownloading || (URL(string: modelURLString) == nil))

                    if isDownloading {
                        ProgressView(value: downloadProgress)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if !status.isEmpty {
                    Text(status).font(.footnote).foregroundStyle(.secondary)
                }
            }

            Section("Local models") {
                let models = ModelManager.shared.listLocalModels()
                Picker("Select model", selection: Binding(get: { selectedModel ?? models.first }, set: { selectedModel = $0 })) {
                    ForEach(models, id: \.self) { url in
                        Text(url.lastPathComponent).tag(Optional(url))
                    }
                }
                .onAppear {
                    if selectedModel == nil {
                        selectedModel = models.first
                    }
                }
                Button(action: loadSelectedModel) {
                    Label("Load Model", systemImage: "memorychip")
                }
                .disabled(selectedModel == nil || isLoadingModel)
            }

            Section("Chat") {
                TextEditor(text: $prompt)
                    .frame(minHeight: 120)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))
                Button(action: generateText) {
                    Label("Generate", systemImage: "bolt.fill")
                }
                .disabled(!engine.isLoaded || isGenerating || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !response.isEmpty {
                    Text(response)
                        .textSelection(.enabled)
                }
            }
        }
        .navigationTitle("On-device LLM")
    }

    private func startDownload() {
        guard let url = URL(string: modelURLString) else {
            status = "Invalid URL"
            return
        }
        isDownloading = true
        downloadProgress = 0
        status = "Starting download…"
        Task {
            do {
                // Simple download without live progress updates
                let fileURL = try await ModelManager.shared.downloadModel(from: url) { prog in
                    // This closure is called at the end in current implementation
                    downloadProgress = prog
                }
                status = "Saved to: \(fileURL.lastPathComponent)"
                isDownloading = false
                downloadProgress = 1
            } catch {
                status = "Download failed: \(error.localizedDescription)"
                isDownloading = false
            }
        }
    }

    private func loadSelectedModel() {
        guard let url = selectedModel else { return }
        isLoadingModel = true
        status = "Loading model…"
        Task {
            do {
                try await engine.loadModel(at: url)
                status = "Model loaded: \(url.lastPathComponent)"
            } catch {
                status = "Load failed: \(error.localizedDescription)"
            }
            isLoadingModel = false
        }
    }

    private func generateText() {
        isGenerating = true
        status = "Generating…"
        let currentPrompt = prompt
        Task {
            do {
                let text = try await engine.generate(for: currentPrompt, maxTokens: 256)
                response = text
                status = "Done"
            } catch {
                status = "Generation failed: \(error.localizedDescription)"
            }
            isGenerating = false
        }
    }
}

#Preview {
    NavigationView { ChatView() }
}

// Note: This uses MockGGUFEngine. Replace with a real GGUF engine implementation conforming to LLMEngine for actual on-device inference.
