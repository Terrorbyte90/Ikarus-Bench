import Foundation

@MainActor
class CostTrackerService: ObservableObject {
    static let shared = CostTrackerService()
    
    @Published var totalCost: Double = 0.0
    @Published var dailyCosts: [String: Double] = [:]
    @Published var monthlyCosts: [String: Double] = [:]
    @Published var modelCosts: [String: Double] = [:]
    
    private let costsKey = "ikarus_costs"
    private let userDefaults = UserDefaults.standard
    
    private init() {
        loadCosts()
    }
    
    func addCost(model: AIModel, inputTokens: Int, outputTokens: Int) {
        let inputCost = Double(inputTokens) / 1_000_000.0 * model.inputPricePerMillion
        let outputCost = Double(outputTokens) / 1_000_000.0 * model.outputPricePerMillion
        let cost = inputCost + outputCost
        
        totalCost += cost
        
        let today = formatDate(Date(), format: "yyyy-MM-dd")
        dailyCosts[today, default: 0] += cost
        
        let month = formatDate(Date(), format: "yyyy-MM")
        monthlyCosts[month, default: 0] += cost
        
        modelCosts[model.id, default: 0] += cost
        
        saveCosts()
    }
    
    func resetCosts() {
        totalCost = 0
        dailyCosts = [:]
        monthlyCosts = [:]
        modelCosts = [:]
        saveCosts()
    }
    
    private func loadCosts() {
        if let data = userDefaults.data(forKey: costsKey),
           let dict = try? JSONDecoder().decode([String: Double].self, from: data) {
            totalCost = dict["total"] ?? 0
            dailyCosts = dict.filter { $0.key.hasPrefix("day_") }.mapValues { $0 }
            monthlyCosts = dict.filter { $0.key.hasPrefix("month_") }.mapValues { $0 }
            modelCosts = dict.filter { $0.key.hasPrefix("model_") }.mapValues { $0 }
        }
    }
    
    private func saveCosts() {
        var dict: [String: Double] = ["total": totalCost]
        for (key, value) in dailyCosts {
            dict["day_\(key)"] = value
        }
        for (key, value) in monthlyCosts {
            dict["month_\(key)"] = value
        }
        for (key, value) in modelCosts {
            dict["model_\(key)"] = value
        }
        if let encoded = try? JSONEncoder().encode(dict) {
            userDefaults.set(encoded, forKey: costsKey)
        }
    }
    
    private func formatDate(_ date: Date, format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "sv_SE")
        return formatter.string(from: date)
    }
}
