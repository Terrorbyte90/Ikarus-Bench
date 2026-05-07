import Foundation

struct MediaGenerationItem: Identifiable, Codable, Equatable {
    enum Kind: String, Codable {
        case image
        case video
    }

    enum Status: String, Codable {
        case generating
        case completed
        case failed
    }

    let id: String
    let kind: Kind
    var prompt: String
    var modelId: String
    var url: String?
    var status: Status
    var cost: Double?
    var createdAt: Date
    var detail: String?

    init(
        id: String = UUID().uuidString,
        kind: Kind,
        prompt: String,
        modelId: String,
        url: String? = nil,
        status: Status = .generating,
        cost: Double? = nil,
        createdAt: Date = Date(),
        detail: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.prompt = prompt
        self.modelId = modelId
        self.url = url
        self.status = status
        self.cost = cost
        self.createdAt = createdAt
        self.detail = detail
    }
}

@MainActor
final class MediaGenerationService: ObservableObject {
    static let shared = MediaGenerationService()

    @Published var items: [MediaGenerationItem] = []
    @Published var isGenerating = false
    @Published var lastError: String?

    private let storageKey = "ikarus_media_generations"
    private let openRouter = OpenRouterService.shared

    private init() {
        load()
    }

    func generateImage(prompt: String, model: AIModel, aspectRatio: String, imageSize: String) async {
        let item = MediaGenerationItem(kind: .image, prompt: prompt, modelId: model.id)
        items.insert(item, at: 0)
        isGenerating = true
        lastError = nil
        save()

        do {
            let result = try await openRouter.generateImage(
                prompt: prompt,
                model: model,
                aspectRatio: aspectRatio,
                imageSize: imageSize
            )
            let imageURL = result.images.first
            let cost = result.usage.map { openRouter.calculateCost(usage: $0, model: model) } ?? model.mediaUnitPrice
            update(item.id) { draft in
                draft.url = imageURL
                draft.status = imageURL == nil ? .failed : .completed
                draft.cost = cost
                draft.detail = imageURL == nil ? "OpenRouter returnerade ingen bild." : result.content
            }
        } catch {
            lastError = error.localizedDescription
            update(item.id) { draft in
                draft.status = .failed
                draft.detail = error.localizedDescription
            }
        }

        isGenerating = false
        save()
    }

    func generateVideo(prompt: String, model: AIModel, duration: Int, resolution: String, aspectRatio: String) async {
        let request = model.validVideoRequest(duration: duration, resolution: resolution, aspectRatio: aspectRatio)
        let estimatedCost = model.estimatedVideoCost(duration: request.duration, resolution: request.resolution, generateAudio: true)
        let item = MediaGenerationItem(kind: .video, prompt: prompt, modelId: model.id, cost: estimatedCost)
        items.insert(item, at: 0)
        isGenerating = true
        lastError = nil
        save()

        do {
            let submitted = try await openRouter.submitVideoGeneration(
                prompt: prompt,
                model: model,
                duration: request.duration,
                resolution: request.resolution,
                aspectRatio: request.aspectRatio,
                generateAudio: true
            )
            update(item.id) { draft in
                draft.detail = "Jobb \(submitted.id): \(submitted.status) · \(request.resolution), \(request.aspectRatio), \(request.duration)s"
            }

            var latest = submitted
            for _ in 0..<60 {
                guard latest.isActive,
                      let pollingURL = latest.pollingURL else { break }
                try await Task.sleep(nanoseconds: 3_000_000_000)
                latest = try await openRouter.pollVideoJob(pollingURL)
                update(item.id) { draft in
                    draft.detail = "Jobb \(latest.id): \(latest.status)"
                }
            }

            update(item.id) { draft in
                if latest.status == "completed" {
                    draft.detail = "Laddar ner video..."
                } else if latest.status == "failed" || latest.status == "cancelled" || latest.status == "expired" {
                    draft.status = .failed
                    draft.detail = latest.error ?? "Videogenereringen misslyckades: \(latest.status)."
                } else {
                    draft.detail = "Videon genereras fortfarande hos OpenRouter."
                }
            }

            if latest.status == "completed" {
                let localURL = try await openRouter.downloadVideoAsset(for: latest)
                update(item.id) { draft in
                    draft.url = localURL
                    draft.status = .completed
                    draft.cost = latest.usage?.cost ?? estimatedCost
                    draft.detail = "Video klar"
                }
            }
        } catch {
            lastError = error.localizedDescription
            update(item.id) { draft in
                draft.status = .failed
                draft.detail = error.localizedDescription
            }
        }

        isGenerating = false
        save()
    }

    private func update(_ id: String, mutate: (inout MediaGenerationItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        mutate(&items[index])
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([MediaGenerationItem].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let encoded = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(encoded, forKey: storageKey)
    }
}
