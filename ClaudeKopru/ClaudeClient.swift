import Foundation

/// Claude API ile konuşan küçük istemci. Sohbet geçmişini kendisi tutar.
final class ClaudeClient {
    struct Turn: Codable { let role: String; let content: String }

    var apiKey: String = ""
    var model: String = "claude-haiku-5-5"
    private(set) var history: [Turn] = []

    /// Saat ekranı küçük: cevaplar kısa ve sade olmalı.
    private let systemPrompt = """
    Sen bir akıllı saat ekranında çalışıyorsun. Kullanıcıyla aynı dilde cevap ver. \
    En fazla 2-4 kısa cümle yaz. Markdown, liste, başlık, emoji ve tablo kullanma; düz metin yaz. \
    Kullanıcı saat klavyesiyle yazdığı için ı/ş/ğ yerine i/s/g yazmış olabilir, bunu doğal karşıla.
    """

    private let maxTurns = 20   // son 10 soru-cevap hatırlanır

    func reset() { history.removeAll() }

    func ask(_ text: String) async throws -> String {
        guard !apiKey.isEmpty else { throw ClaudeError.noKey }

        history.append(Turn(role: "user", content: text))
        if history.count > maxTurns { history.removeFirst(history.count - maxTurns) }
        // API ilk mesajın "user" olmasını istiyor
        while let first = history.first, first.role != "user" { history.removeFirst() }

        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.timeoutInterval = 40
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        req.setValue("application/json", forHTTPHeaderField: "content-type")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 400,
            "system": systemPrompt,
            "messages": history.map { ["role": $0.role, "content": $0.content] }
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            history.removeLast()
            throw ClaudeError.badResponse(status)
        }
        if status != 200 {
            history.removeLast()
            let msg = (json["error"] as? [String: Any])?["message"] as? String ?? "HTTP \(status)"
            throw ClaudeError.api(msg)
        }

        let blocks = json["content"] as? [[String: Any]] ?? []
        let answer = blocks.compactMap { $0["type"] as? String == "text" ? $0["text"] as? String : nil }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        history.append(Turn(role: "assistant", content: answer))
        return answer.isEmpty ? "(boş cevap)" : answer
    }
}

enum ClaudeError: LocalizedError {
    case noKey
    case badResponse(Int)
    case api(String)

    var errorDescription: String? {
        switch self {
        case .noKey: return "API anahtarı girilmemiş"
        case .badResponse(let s): return "Anlaşılmayan cevap (HTTP \(s))"
        case .api(let m): return m
        }
    }
}
