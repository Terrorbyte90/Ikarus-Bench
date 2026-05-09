import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct ChatInputBar: View {
    @Binding var text: String
    @Binding var selectedModel: AIModel
    @Binding var attachments: [Message.Attachment]
    let isGenerating: Bool
    @Binding var showModelSelector: Bool
    @Binding var showVoiceMode: Bool
    let onParams: () -> Void
    let focus: FocusState<Bool>.Binding
    let onSend: () -> Void
    /// Called when the user taps the stop button while a response is generating.
    var onStop: (() -> Void)? = nil

    // MARK: - Single pressed-button state (replaces 5 separate booleans)
    private enum ButtonID { case send, plus, model, params, voice }
    @State private var pressedButtonID: ButtonID? = nil

    @State private var showAttachments = false
    @State private var showPhotoPicker = false
    @State private var showCameraPicker = false
    @State private var showDocumentPicker = false

    private let teal = Color(hex: "2A7A7F")
    private let voiceTeal = Color(hex: "38686A")
    private let inputBg = Color.white
    private let textMuted = Color(hex: "8E8E93")
    private let textPrimary = Color(hex: "1A1A1A")

    var body: some View {
        VStack(spacing: 0) {
            // MARK: Attachment chips (shown when attachments are pending)
            if !attachments.isEmpty {
                attachmentChipsRow
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    .padding(.bottom, 4)
            }

            TextField("Ställ en fråga...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 16))
                .foregroundColor(textPrimary)
                .lineLimit(1...6)
                .focused(focus)
                .submitLabel(.send)
                .onSubmit {
                    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        onSend()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, text.isEmpty ? 10 : 8)

            HStack(spacing: 8) {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showAttachments = true
                }) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(Color(hex: "3A3A3C"))
                            .frame(width: 34, height: 34)
                            .background(Color(hex: "F2F2F2"))
                            .clipShape(Circle())

                        if !attachments.isEmpty {
                            Circle()
                                .fill(teal)
                                .frame(width: 9, height: 9)
                                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                                .offset(x: 1, y: -1)
                        }
                    }
                }
                .scaleEffect(pressedButtonID == .plus ? 0.92 : 1.0)
                .animation(.spring(response: 0.22, dampingFraction: 0.65), value: pressedButtonID)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in pressedButtonID = .plus }
                        .onEnded { _ in pressedButtonID = nil }
                )

                Button(action: {
                    UISelectionFeedbackGenerator().selectionChanged()
                    showModelSelector = true
                }) {
                    ModelIconView(model: selectedModel, size: 34)
                }
                .scaleEffect(pressedButtonID == .model ? 0.92 : 1.0)
                .animation(.spring(response: 0.22, dampingFraction: 0.65), value: pressedButtonID)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in pressedButtonID = .model }
                        .onEnded { _ in pressedButtonID = nil }
                )

                Spacer()

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onParams()
                }) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16))
                        .foregroundColor(Color(hex: "3A3A3C"))
                        .frame(width: 34, height: 34)
                        .background(Color(hex: "F2F2F2"))
                        .clipShape(Circle())
                }
                .scaleEffect(pressedButtonID == .params ? 0.92 : 1.0)
                .animation(.spring(response: 0.22, dampingFraction: 0.65), value: pressedButtonID)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in pressedButtonID = .params }
                        .onEnded { _ in pressedButtonID = nil }
                )

                if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        showVoiceMode = true
                    }) {
                        Image(systemName: "mic")
                            .font(.system(size: 16))
                            .foregroundColor(Color(hex: "3A3A3C"))
                            .frame(width: 34, height: 34)
                            .background(Color(hex: "F2F2F2"))
                            .clipShape(Circle())
                    }
                    .scaleEffect(pressedButtonID == .voice ? 0.92 : 1.0)
                    .animation(.spring(response: 0.22, dampingFraction: 0.65), value: pressedButtonID)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in pressedButtonID = .voice }
                            .onEnded { _ in pressedButtonID = nil }
                    )
                    .transition(.scale(scale: 0.8).combined(with: .opacity))
                }

                // MARK: Send / Stop button
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    if isGenerating {
                        onStop?()
                    } else if canSend {
                        onSend()
                    }
                }) {
                    Image(systemName: isGenerating ? "stop.fill" : "arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(isGenerating ? teal : (canSend ? teal : voiceTeal.opacity(0.65)))
                        .clipShape(Circle())
                        .animation(.spring(response: 0.28, dampingFraction: 0.7), value: isGenerating)
                        .animation(.spring(response: 0.28, dampingFraction: 0.7), value: canSend)
                }
                .scaleEffect(pressedButtonID == .send ? 0.88 : 1.0)
                .animation(.spring(response: 0.2, dampingFraction: 0.6), value: pressedButtonID)
                .disabled(!isGenerating && !canSend)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in if isGenerating || canSend { pressedButtonID = .send } }
                        .onEnded { _ in pressedButtonID = nil }
                )
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.75), value: text.isEmpty)
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(inputBg)
                .shadow(color: Color.black.opacity(0.08), radius: 22, x: 0, y: 8)
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 10).onChanged { value in
                if value.translation.height > 8 {
                    focus.wrappedValue = false
                    hideKeyboard()
                }
            }
        )
        .sheet(isPresented: $showAttachments) {
            AttachmentSheet(
                onPhoto: { showPhotoPicker = true },
                onCamera: { showCameraPicker = true },
                onFile: { showDocumentPicker = true },
                attachmentCount: attachments.count
            )
            .presentationDetents([.height(260)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoLibraryPicker { image in
                if image != nil {
                    let att = Message.Attachment(fileName: "Foto.jpg", fileType: .image)
                    attachments.append(att)
                }
            }
        }
        .sheet(isPresented: $showCameraPicker) {
            CameraPicker { image in
                if image != nil {
                    let att = Message.Attachment(fileName: "Kamera.jpg", fileType: .image)
                    attachments.append(att)
                }
            }
        }
        .sheet(isPresented: $showDocumentPicker) {
            DocumentPicker { urls in
                for url in urls {
                    let name = url.lastPathComponent
                    let fileType: Message.Attachment.FileType = {
                        let ext = url.pathExtension.lowercased()
                        if ["jpg","jpeg","png","gif","heic","webp"].contains(ext) { return .image }
                        if ["swift","py","js","ts","kt","java","c","cpp","h","cs","go","rb","rs","sh"].contains(ext) { return .code }
                        return .document
                    }()
                    let att = Message.Attachment(fileName: name, fileType: fileType)
                    attachments.append(att)
                }
            }
        }
    }

    // MARK: - Attachment chips
    private var attachmentChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(attachments) { att in
                    HStack(spacing: 6) {
                        Image(systemName: att.fileType.iconName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(teal)
                        Text(att.fileName)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(textPrimary)
                            .lineLimit(1)
                        Button {
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                                attachments.removeAll { $0.id == att.id }
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(teal.opacity(0.08))
                    .clipShape(Capsule())
                }
            }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachments.isEmpty
    }
}

// MARK: - Attachment Sheet (shows options, actual pickers handled in ChatInputBar)
private struct AttachmentSheet: View {
    let onPhoto: () -> Void
    let onCamera: () -> Void
    let onFile: () -> Void
    let attachmentCount: Int
    @Environment(\.dismiss) private var dismiss

    private let sheetBg = Color(hex: "F2F1EE")
    private let textPrimary = Color(hex: "1A1A1A")
    private let textMuted = Color(hex: "8E8E93")

    var body: some View {
        ZStack {
            sheetBg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Bilagor")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(textPrimary)
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(textMuted)
                            .frame(width: 28, height: 28)
                            .background(Color(hex: "E8E7E3"))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 12)

                VStack(spacing: 8) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onPhoto() }
                    } label: {
                        attachmentRow(icon: "photo", title: "Fotobibliotek")
                    }
                    .buttonStyle(.plain)

                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onCamera() }
                    } label: {
                        attachmentRow(icon: "camera", title: "Kamera")
                    }
                    .buttonStyle(.plain)

                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onFile() }
                    } label: {
                        attachmentRow(icon: "doc", title: "Fil")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)

                if attachmentCount > 0 {
                    Text("\(attachmentCount) bilagor redo att skickas")
                        .font(.system(size: 12))
                        .foregroundColor(textMuted)
                        .padding(.top, 14)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private func attachmentRow(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundColor(Color(hex: "555555"))
                .frame(width: 28)
            Text(title)
                .font(.system(size: 16))
                .foregroundColor(textPrimary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - PHPickerViewController wrapper (photo library)
private struct PhotoLibraryPicker: UIViewControllerRepresentable {
    let onPick: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: (UIImage?) -> Void
        init(onPick: @escaping (UIImage?) -> Void) { self.onPick = onPick }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
                onPick(nil)
                return
            }
            provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                DispatchQueue.main.async {
                    self?.onPick(object as? UIImage)
                }
            }
        }
    }
}

// MARK: - UIImagePickerController wrapper (camera)
private struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onPick: (UIImage?) -> Void
        init(onPick: @escaping (UIImage?) -> Void) { self.onPick = onPick }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            picker.dismiss(animated: true)
            onPick(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
            onPick(nil)
        }
    }
}

// MARK: - UIDocumentPickerViewController wrapper
private struct DocumentPicker: UIViewControllerRepresentable {
    let onPick: ([URL]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [.item]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: ([URL]) -> Void
        init(onPick: @escaping ([URL]) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onPick([])
        }
    }
}

// MARK: - ModelIconView
struct ModelIconView: View {
    let model: AIModel
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            Circle()
                .fill(background)
                .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 0.5))
                .frame(width: size, height: size)

            if model.iconName == "applelogo" {
                Image(systemName: "applelogo")
                    .font(.system(size: size * 0.48, weight: .medium))
                    .foregroundColor(.black)
            } else {
                ProviderLogoMark(kind: model.iconName, size: size * 0.70)
                    .foregroundColor(foreground)
            }
        }
        .accessibilityLabel(model.name)
    }

    private var background: Color {
        switch model.iconName {
        case "claude": return Color(hex: "F3E7DD")
        case "gemini": return Color(hex: "E8F0FE")
        case "chatgpt": return Color(hex: "E7F4F0")
        case "deepseek": return Color(hex: "EAF0FF")
        case "minimax": return Color(hex: "F6EAFE")
        case "llama": return Color(hex: "FFF0E2")
        case "kimi": return Color(hex: "ECEBFF")
        case "grok": return Color(hex: "EEEEEE")
        case "qwen": return Color(hex: "E8F5F5")
        default: return Color(hex: "F2F1EE")
        }
    }

    private var foreground: Color {
        switch model.iconName {
        case "claude": return Color(hex: "A55F3F")
        case "gemini": return Color(hex: "4285F4")
        case "chatgpt": return Color(hex: "10A37F")
        case "deepseek": return Color(hex: "315DCA")
        case "minimax": return Color(hex: "7A39B8")
        case "llama": return Color(hex: "C56B20")
        case "kimi": return Color(hex: "5856D6")
        case "grok": return Color(hex: "111111")
        case "qwen": return Color(hex: "2A7A7F")
        default: return Color(hex: "1A1A1A")
        }
    }
}

private struct ProviderLogoMark: View {
    let kind: String
    let size: CGFloat

    var body: some View {
        ZStack {
            switch kind {
            case "chatgpt":
                OpenAIKnotMark(size: size)
            case "claude":
                ClaudeSparkMark(size: size)
            case "gemini":
                GeminiMark(size: size)
            case "deepseek":
                DeepSeekMark(size: size)
            case "qwen":
                Image(systemName: "hexagon.fill")
                    .font(.system(size: size * 0.84, weight: .semibold))
                    .overlay(
                        Text("Q")
                            .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    )
            case "grok":
                Text("𝕏")
                    .font(.system(size: size * 0.78, weight: .semibold))
            case "llama":
                Text("∞")
                    .font(.system(size: size * 0.86, weight: .semibold))
            case "kimi":
                Text("K")
                    .font(.system(size: size * 0.68, weight: .bold, design: .rounded))
            case "minimax":
                Text("M")
                    .font(.system(size: size * 0.64, weight: .black, design: .rounded))
            default:
                Image(systemName: "sparkles")
                    .font(.system(size: size * 0.70, weight: .semibold))
            }
        }
        .frame(width: size, height: size)
    }
}

private struct OpenAIKnotMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                Capsule(style: .continuous)
                    .stroke(lineWidth: size * 0.075)
                    .frame(width: size * 0.46, height: size * 0.24)
                    .offset(y: -size * 0.18)
                    .rotationEffect(.degrees(Double(index) * 60))
            }
        }
        .frame(width: size, height: size)
    }
}

private struct ClaudeSparkMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                Capsule(style: .continuous)
                    .frame(width: size * 0.10, height: index.isMultiple(of: 2) ? size * 0.52 : size * 0.34)
                    .rotationEffect(.degrees(Double(index) * 45))
            }
        }
        .frame(width: size, height: size)
    }
}

private struct GeminiMark: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: size * 0.82, weight: .semibold))
            .foregroundStyle(
                LinearGradient(
                    colors: [Color(hex: "4285F4"), Color(hex: "A142F4"), Color(hex: "34A853")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

private struct DeepSeekMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Image(systemName: "drop.fill")
                .font(.system(size: size * 0.72, weight: .semibold))
                .rotationEffect(.degrees(-90))
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: size * 0.18, height: size * 0.18)
                .offset(x: size * 0.14, y: -size * 0.07)
        }
    }
}

private struct ChatInputBarPreviewHost: View {
    @State private var text = ""
    @State private var model = AIModel.defaultModel
    @State private var attachments: [Message.Attachment] = []
    @State private var showModelSelector = false
    @State private var showVoiceMode = false
    @FocusState private var focused: Bool

    var body: some View {
        ChatInputBar(
            text: $text,
            selectedModel: $model,
            attachments: $attachments,
            isGenerating: false,
            showModelSelector: $showModelSelector,
            showVoiceMode: $showVoiceMode,
            onParams: {},
            focus: $focused,
            onSend: {}
        )
        .padding()
        .background(Color(hex: "F9F9F9"))
    }
}

#Preview {
    ChatInputBarPreviewHost()
}
