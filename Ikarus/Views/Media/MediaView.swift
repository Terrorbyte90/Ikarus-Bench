import SwiftUI
import AVKit

struct MediaView: View {
    @ObservedObject private var storage = StorageService.shared
    @ObservedObject private var media = MediaGenerationService.shared

    @State private var mode: MediaGenerationItem.Kind = .image
    @State private var prompt = ""
    @State private var imageModel: AIModel = AIModel.imageGenerationModels.first ?? AIModel.allModels.first ?? AIModel.safestDefaultModel
    @State private var videoModel: AIModel = AIModel.videoGenerationModels.first ?? AIModel.allModels.first ?? AIModel.safestDefaultModel
    @State private var showModelSelector = false
    @State private var aspectRatio = "16:9"
    @State private var imageSize = "1K"
    @State private var videoResolution = "720p"
    @State private var videoDuration = 4
    @State private var keyboardHeight: CGFloat = 0
    @FocusState private var inputFocused: Bool

    private let teal = Color(hex: "2A7A7F")
    private let bg = Color(hex: "F9F9F9")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")
    private let textFaint = Color(hex: "BCBCBE")

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                bg.ignoresSafeArea(.container)

                VStack(spacing: 0) {
                    controls
                    gallery
                }
                .padding(.bottom, 128)
                .contentShape(Rectangle())
                .onTapGesture { hideKeyboard() }

                composer
                    .padding(.horizontal, 16)
                    .padding(.bottom, mediaInputBottomPadding(safeAreaBottom: geometry.safeAreaInsets.bottom))
                }
        }
        .onAppear {
            imageModel = AIModel.model(by: storage.settings.imageGenModelId) ?? AIModel.imageGenerationModels.first ?? imageModel
            videoModel = AIModel.model(by: storage.settings.videoGenModelId) ?? AIModel.videoGenerationModels.first ?? videoModel
            normalizeVideoOptions(for: videoModel)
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
        .onChange(of: imageModel) { _, model in
            storage.updateSetting(\.imageGenModelId, value: model.id)
        }
        .onChange(of: videoModel) { _, model in
            storage.updateSetting(\.videoGenModelId, value: model.id)
            normalizeVideoOptions(for: model)
        }
        .onChange(of: mode) { _, newMode in
            if newMode == .video {
                normalizeVideoOptions(for: videoModel)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            updateKeyboardHeight(notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
            updateKeyboardHeight(notification, forceHidden: true)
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
                        ForEach(currentAspectRatios, id: \.self) { value in
                            Button(value) { aspectRatio = value }
                        }
                    } label: {
                        aspectRatioChip(aspectRatio)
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
                            ForEach(videoModel.supportedVideoResolutions, id: \.self) { value in
                                Button(value) { videoResolution = value }
                            }
                        } label: {
                            chipLabel(title: videoResolution, subtitle: "Upplösning", icon: "video")
                        }

                        Menu {
                            ForEach(videoModel.supportedVideoDurations, id: \.self) { value in
                                Button("\(value)s") { videoDuration = value }
                            }
                        } label: {
                            chipLabel(title: "\(videoDuration)s", subtitle: "Längd", icon: "timer")
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            if let error = media.lastError {
                Text(error)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(hex: "FF3B30"))
                    .lineLimit(3)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                } else if item.kind == .video, let url = item.url, let videoURL = videoURL(from: url) {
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

            if item.status == .failed, let detail = item.detail {
                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(hex: "FF3B30"))
                    .lineLimit(3)
            }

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

    private var currentAspectRatios: [String] {
        mode == .image ? ["1:1", "16:9", "9:16", "4:3", "3:4"] : videoModel.supportedVideoAspectRatios
    }

    private var canGenerate: Bool {
        !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !media.isGenerating
    }

    private var estimatedCost: String {
        if mode == .image {
            return "Estimat \(currentModel.priceDisplay)"
        }
        let request = videoModel.validVideoRequest(duration: videoDuration, resolution: videoResolution, aspectRatio: aspectRatio)
        let dynamicCost = videoModel.estimatedVideoCost(duration: request.duration, resolution: request.resolution, generateAudio: true)
        return String(format: "Estimat $%.4f för %ds", dynamicCost, request.duration)
    }

    private func generate() {
        let cleaned = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        normalizeVideoOptions(for: videoModel)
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

    private func normalizeVideoOptions(for model: AIModel) {
        let request = model.validVideoRequest(duration: videoDuration, resolution: videoResolution, aspectRatio: aspectRatio)
        videoDuration = request.duration
        videoResolution = request.resolution
        aspectRatio = request.aspectRatio
    }

    private func videoURL(from value: String) -> URL? {
        if let url = URL(string: value), url.scheme != nil {
            return url
        }
        return URL(fileURLWithPath: value)
    }

    private func mediaInputBottomPadding(safeAreaBottom: CGFloat) -> CGFloat {
        let base: CGFloat = inputFocused ? 6 : 12
        guard keyboardHeight > 0 else { return base }
        return keyboardHeight + 6
    }

    private func updateKeyboardHeight(_ notification: Notification, forceHidden: Bool = false) {
        guard !forceHidden,
              let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            withKeyboardAnimation(notification) { keyboardHeight = 0 }
            return
        }
        let visibleHeight = max(0, UIScreen.main.bounds.height - frame.minY)
        withKeyboardAnimation(notification) { keyboardHeight = visibleHeight }
    }

    private func withKeyboardAnimation(_ notification: Notification, updates: @escaping () -> Void) {
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        withAnimation(.easeOut(duration: duration), updates)
    }

    private func aspectRatioChip(_ value: String) -> some View {
        HStack(spacing: 8) {
            AspectRatioThumbnail(value: value, color: teal)
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(textPrimary)
                Text("Format")
                    .font(.system(size: 10))
                    .foregroundColor(textMuted)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 42)
        .background(Color.white)
        .clipShape(Capsule())
    }
}

private struct AspectRatioThumbnail: View {
    let value: String
    let color: Color

    private var ratio: CGFloat {
        let parts = value.split(separator: ":").compactMap { Double($0) }
        guard parts.count == 2, parts[1] > 0 else { return 1 }
        return CGFloat(parts[0] / parts[1])
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .stroke(color.opacity(0.8), lineWidth: 1.4)
            .background(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(color.opacity(0.10))
            )
            .aspectRatio(ratio, contentMode: .fit)
            .frame(width: 28, height: 22)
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
