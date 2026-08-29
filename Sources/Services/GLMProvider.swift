import Foundation
import os

/// GLM Provider — OpenAI 兼容，仅改 endpoint。
/// 智谱 GLM-4.5 使用与 OpenAI 相同的 chat/completions 接口格式。
class GLMProvider: OpenAIProvider {
    init() {
        super.init(endpoint: URL(string: "https://open.bigmodel.cn/api/coding/paas/v4/chat/completions")!)
    }

    /// GLM model list endpoint. Uses the JWT token scheme but plain Bearer works for API keys.
    override func fetchModels(apiKey: String) async -> [String] {
        let fallback = APIProvider.glm.suggestedModels
        do {
            var request = URLRequest(url: URL(string: "https://open.bigmodel.cn/api/paas/v4/models")!)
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
