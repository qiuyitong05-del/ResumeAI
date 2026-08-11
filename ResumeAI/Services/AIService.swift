import Foundation

final class AIService {
    static let shared = AIService()

    private let defaults = UserDefaults.standard
    private let apiKeyKey = "resume_ai_api_key"
    private let apiEndpointKey = "resume_ai_api_endpoint"
    private let modelKey = "resume_ai_model"

    var apiKey: String {
        get { defaults.string(forKey: apiKeyKey) ?? "" }
        set { defaults.set(newValue, forKey: apiKeyKey) }
    }

    var apiEndpoint: String {
        get { defaults.string(forKey: apiEndpointKey) ?? "https://api.deepseek.com/v1/chat/completions" }
        set { defaults.set(newValue, forKey: apiEndpointKey) }
    }

    var model: String {
        get { defaults.string(forKey: modelKey) ?? "deepseek-chat" }
        set { defaults.set(newValue, forKey: modelKey) }
    }

    var isConfigured: Bool { !apiKey.isEmpty }

    private init() {}

    /// 调用 AI 优化简历，返回 JSON 字符串
    func optimizeResume(rawInput: String, language: String = "zh") async throws -> String {
        guard isConfigured else {
            throw AIError.notConfigured
        }

        let systemPrompt = buildSystemPrompt(language: language)
        let userPrompt = "以下是我的简历原始信息，请帮我优化整理：\n\n\(rawInput)"

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ],
            "temperature": 0.3,
            "max_tokens": 4096
            // 注意：不传 response_format，DeepSeek 对 json_object 支持不稳定
            // 改用 prompt 指引 + 手动清洗 markdown 包裹
        ]

        var request = URLRequest(url: URL(string: apiEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 90
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? ""
            throw AIError.apiError(statusCode: httpResponse.statusCode, body: errorBody)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let rawContent = message["content"] as? String else {
            throw AIError.parseError
        }

        // 清洗响应：去掉 markdown 代码块包裹（```json ... ```）
        return stripMarkdownFences(rawContent)
    }

    /// 去掉 AI 响应中可能包裹的 markdown 代码块标记
    private func stripMarkdownFences(_ text: String) -> String {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // 去掉开头的 ```json 或 ```
        if cleaned.hasPrefix("```") {
            // 找到第一个换行，跳过整行
            if let newlineIndex = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: newlineIndex)...])
            } else {
                // 只有 ``` 没有内容
                cleaned = cleaned.replacingOccurrences(of: "```", with: "")
            }
        }

        // 去掉结尾的 ```
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }

        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func buildSystemPrompt(language: String) -> String {
        let lang = language == "zh" ? "中文" : "English"
        return """
        You are a professional Chinese resume writer. Your task is to take the user's rough, casual input and transform it into a polished, professional one-page resume following the Chinese HR-standard format.

        This resume will be rendered on A4 paper (210mm × 297mm) with 2.54cm margins. All content MUST fit on one page — be concise and impactful.

        RULES:
        1. Output ONLY valid JSON — no markdown, no explanations, no code fences.
        2. Language: \(lang).
        3. Be CONCISE — every word must earn its place. Use short, punchy phrases. No fluff.
        4. Quantify achievements with reasonable numbers (e.g. "提升30%转化率", "管理5人团队", "日处理订单200+").
        5. If the user only gives sketchy info, fill in reasonable, industry-appropriate details.
        6. Fill in ALL fields — infer defaults from context if not provided.
        7. Experience bullets: 2-3 per role, each within one line (about 25 Chinese characters max).
        8. Summary (自我评价): 1-2 sentences, professional and confident, no more than 80 Chinese characters.
        9. Skills (专业技能): 6-10 relevant skills categorised by type (e.g. "设计软件：PS、AI" or "办公软件：Word、Excel"). Join them as separate array items.
        10. Education: include school, degree/major, dates. Add relevant courses or honours in a compact format within the degree field (e.g. "本科 | 视觉传达设计").
        11. The "location" field = 现居地 (current city/province).
        12. The "title" field = 求职意向 (desired position).
        13. The "linkedin" field = 作品集链接 (portfolio link, if any).

        JSON STRUCTURE (always include all fields):
        {
          "name": "姓名",
          "title": "求职意向",
          "email": "email@example.com",
          "phone": "138-XXXX-XXXX",
          "location": "XX省XX市",
          "linkedin": "portfolio-link.com",
          "summary": "1-2句自我评价，简洁有力",
          "experience": [
            {
              "company": "公司名称",
              "role": "岗位名称",
              "duration": "2020.09 - 2023.06",
              "bullets": ["亮点1", "亮点2", "亮点3"]
            }
          ],
          "education": [
            {
              "school": "学校名称",
              "degree": "本科 | 专业名称",
              "year": "2020.09 - 2024.06"
            }
          ],
          "skills": ["设计软件：PS、AI、剪映", "办公软件：Word、Excel、PPT", "综合能力：项目管理、需求沟通"],
          "languages": ["中文（母语）", "英语（CET-6）"],
          "certifications": ["证书名称"]
        }
        """
    }
}

enum AIError: LocalizedError {
    case notConfigured
    case networkError(String)
    case apiError(statusCode: Int, body: String)
    case parseError

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "请先设置 API Key（设置 → API 配置）"
        case .networkError(let msg):
            return "网络错误: \(msg)"
        case .apiError(let code, let body):
            if code == 401 { return "API Key 无效，请检查设置" }
            if code == 429 { return "请求太频繁，请稍后再试" }
            if code == 402 { return "API 余额不足" }
            return "API 错误 (\(code)): \(String(body.prefix(200)))"
        case .parseError:
            return "AI 返回格式异常，请重试"
        }
    }
}
