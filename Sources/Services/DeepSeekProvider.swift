import Foundation
import os

/// DeepSeek Provider — 完全 OpenAI 兼容，仅改 endpoint。
class DeepSeekProvider: OpenAIProvider {
    init() {
        super.init(endpoint: URL(string: "https://api.deepseek.com/v1/chat/completions")!)
    }

    /// DeepSeek returns all models; no filtering needed since their catalog is small.
    override func fetchModels(apiKey: String) async -> [String] {
        let fallback = APIProvider.deepseek.suggestedModels
        do {
            var request = URLRequest(url: URL(string: "https://api.deepseek.com/v1/models")!)
            request.httpMethod = "GET"
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                Self.log.error("fetchModels HTTP \(code)")
                return fallback
            }

            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataArray = json["data"] as? [[String: Any]] else {
                Self.log.error("fetchModels: unexpected JSON shape")
                return fallback
            }

            let ids = dataArray.compactMap { $0["id"] as? String }.sorted()
            Self.log.info("fetchModels: got \(ids.count) models")
            return ids
        } catch {
            Self.log.error("fetchModels error: \(error.localizedDescription)")
            return fallback
        }
    }
}
