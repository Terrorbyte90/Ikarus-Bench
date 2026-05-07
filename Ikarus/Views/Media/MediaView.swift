import SwiftUI
import AVKit

struct MediaView: View {
    @StateObject private var storage = StorageService.shared
    @StateObject private var media = MediaGenerationService.shared

    @State private var mode: MediaGenerationItem.Kind = .image
    @State private var prompt = ""
    @State private var imageModel: AIModel = AIModel.imageGenerationModels.first!
    @State private var videoModel: AIModel = AIModel.videoGenerationModels.first!
    @State private var showModelSelector = false
    @State private var aspectRatio = "16:9"
    @State private var imageSize = "1K"
    @State private var videoResolution = "720p"
    @State private var videoDuration = 5
    @FocusState private var inputFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        ZStack(alignment: .bottom) {
            bg.ignoresSafeArea()

            VStack(spacing: 0) {
                controls
                gallery
            }
            .contentShape(Rectangle())
            .onTapGesture { hideKeyboard() }

            composer
                .padding(.horizontal, 16)
                .padding(.bottom, inputFocused ? 6 : 12)
        }
        .onAppear {
            imageModel = AIModel.model(by: storage.settings.imageGenModelId) ?? AIModel.imageGenerationModels.first!
            videoModel = AIModel.model(by: storage.settings.videoGenModelId) ?? AIModel.videoGenerationModels.first!
        }
        .sheet(isPresented: $showModelSelector) {
            ModelSelectorSheet(
                selectedModel: mode == .image ? $imageModel : $videoModel,
                availableModels: mode == .image ? AIModel.imageGenerationModels : AIModel.videoGenerationModels,
                showsThinkingToggle: false
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: imageModel) { model in
            storage.updateSetting(\.imageGenModelId, value: model.id)
        }
        .onChange(of: videoModel) { model in
            storage.updateSetting(\.videoGenModelId, value: model.id)
        }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            Picker("", selection: $mode) {
                Text("Bild").tag(MediaGenerationItem.Kind.image)
                Text("Video").tag(MediaGenerationItem.Kind.video)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    controlChip(title: currentModel.name, subtitle: currentModel.priceDisplay, icon: "sparkles") {
                        showModelSelector = true
                    }

                    Menu {
                        ForEach(["1:1", "16:9", "9:16", "4:3", "3:4"], id: \.self) { value in
                            Button(value) { aspectRatio = value }
                        }
                    } label: {
                        chipLabel(title: aspectRatio, subtitle: "Format", icon: "rectangle.ratio")
                    }

                    if mode == .image {
                        Menu {
                            ForEach(["0.5K", "1K", "2K", "4K"], id: \.self) { value in
                                Button(value) { imageSize = value }
                            }
                        } label: {
                            chipLabel(title: imageSize, subtitle: "Upplösning", icon: "photo")
                        }
                    } else {
                        Menu {
                            ForEach(["480p", "720p", "1080p", "4K"], id: \.self) { value in
                                Button(value) { videoResolution = value }
                            }
                        } label: {
                            chipLabel(title: videoResolution, subtitle: "Upplösning", icon: "video")
                        }

                        Stepper("\(videoDuration)s", value: $videoDuration, in: 3...15)
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background(Color.white)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    private var gallery: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(media.items.filter { $0.kind == mode }) { item in
                    mediaTile(item)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 150)
            .padding(.top, 8)
        }
        .overlay {
            if media.items.filter({ $0.kind == mode }).isEmpty {
                emptyState
            }
        }
    }

    private var composer: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                TextField(mode == .image ? "Beskriv bilden..." : "Beskriv videon...", text: $prompt, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16))
                    .foregroundColor(textPrimary)
                    .lineLimit(1...5)
                    .focused($inputFocused)
                    .submitLabel(.send)
                    .onSubmit { generate() }

                Button(action: generate) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(canGenerate ? teal : teal.opacity(0.4))
                        .clipShape(Circle())
                }
                .disabled(!canGenerate)
            }

            HStack {
                Text(estimatedCost)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(textMuted)
                Spacer()
                Text(currentModel.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(teal)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.10), radius: 24, x: 0, y: 10)
        )
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: mode == .image ? "photo.on.rectangle.angled" : "film.stack")
                .font(.system(size: 42))
                .foregroundColor(textFaint)
            Text(mode == .image ? "Dina bilder visas här" : "Dina filmer visas här")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(textPrimary)
            Text("Skriv en prompt längst ner och generera med vald OpenRouter-modell.")
                .font(.system(size: 14))
                .foregroundColor(textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .padding(.bottom, 90)
    }

    private func mediaTile(_ item: MediaGenerationItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(hex: "EDEBE6"))
                    .aspectRatio(mode == .image ? 1 : 16 / 10, contentMode: .fit)

                if item.status == .generating {
                    ProgressView()
                        .tint(teal)
                } else if item.kind == .image, let url = item.url {
                    GeneratedImageView(dataURL: url)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else if item.kind == .video, let url = item.url, let videoURL = URL(string: url) {
                    VideoPlayer(player: AVPlayer(url: videoURL))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else {
                    Image(systemName: item.status == .failed ? "exclamationmark.triangle" : "sparkles")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(textFaint)
                }
            }

            Text(item.prompt)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(textPrimary)
                .lineLimit(2)

            HStack {
                Text(AIModel.model(by: item.modelId)?.name ?? item.modelId)
                    .lineLimit(1)
                Spacer()
                if let cost = item.cost {
                    Text(String(format: "$%.4f", cost))
                }
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(textFaint)
        }
        .padding(10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.045), radius: 10, x: 0, y: 4)
    }

    private func controlChip(title: String, subtitle: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            chipLabel(title: title, subtitle: subtitle, icon: icon)
        }
        .buttonStyle(.plain)
    }

    private func chipLabel(title: String, subtitle: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(teal)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(textMuted)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(Color.white)
        .clipShape(Capsule())
    }

    private var currentModel: AIModel {
        mode == .image ? imageModel : videoModel
    }

    private var canGenerate: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !media.isGenerating
    }

    private var estimatedCost: String {
        if mode == .image {
            return "Estimat \(currentModel.priceDisplay)"
        }
        let cost = (currentModel.mediaUnitPrice ?? 0) * Double(videoDuration)
        return String(format: "Estimat $%.4f för %ds", cost, videoDuration)
    }

    private func generate() {
        let cleaned = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        prompt = ""
        hideKeyboard()
        Task {
            if mode == .image {
                await media.generateImage(prompt: cleaned, model: imageModel, aspectRatio: aspectRatio, imageSize: imageSize)
            } else {
                await media.generateVideo(prompt: cleaned, model: videoModel, duration: videoDuration, resolution: videoResolution, aspectRatio: aspectRatio)
            }
        }
    }

    private func hideKeyboard() {
        inputFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

private struct GeneratedImageView: View {
    let dataURL: String

    var body: some View {
        if let image = imageFromDataURL(dataURL) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else if let url = URL(string: dataURL) {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().aspectRatio(contentMode: .fill)
                } else {
                    Color(hex: "EDEBE6")
                }
            }
        } else {
            Color(hex: "EDEBE6")
        }
    }

    private func imageFromDataURL(_ value: String) -> UIImage? {
        guard let comma = value.firstIndex(of: ",") else { return nil }
        let base64 = String(value[value.index(after: comma)...])
        guard let data = Data(base64Encoded: base64) else { return nil }
        return UIImage(data: data)
    }
}

#Preview {
    MediaView()
}
