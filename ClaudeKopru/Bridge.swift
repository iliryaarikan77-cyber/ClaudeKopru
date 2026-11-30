import Foundation
import SwiftUI

/// Uygulamanın beyni: saatten gelen soruyu Claude'a sorar, cevabı saate yollar.
@MainActor
final class Bridge: ObservableObject {
    struct LogLine: Identifiable {
        let id = UUID()
        let fromUser: Bool
        let text: String
    }

    @Published var log: [LogLine] = []
    @Published var watchStatus = "Başlatılıyor..."
    @Published var busy = false
    @Published var keepAliveOn = false

    @Published var model: String = UserDefaults.standard.string(forKey: "model") ?? "claude-haiku-5-5" {
        didSet { UserDefaults.standard.set(model, forKey: "model") }
    }

    private let claude = ClaudeClient()
    private let keepAlive = KeepAlive()
    #if canImport(WearEngineSDK)
    private var link: WatchLink = WearEngineLink()
    #else
    private var link: WatchLink = PlaceholderLink()
    #endif
    private var started = false

    var hasKey: Bool { !(Keychain.load("apiKey") ?? "").isEmpty }

    func start() {
        guard !started else { return }
        started = true

        link.onStatus = { [weak self] s in
            Task { @MainActor in self?.watchStatus = s }
        }
        link.onMessage = { [weak self] json in
            Task { @MainActor in self?.handleWatchMessage(json) }
        }
        link.start()

        if UserDefaults.standard.bool(forKey: "keepAlive") { setKeepAlive(true) }
    }

    func saveKey(_ key: String) {
        Keychain.save("apiKey", key.trimmingCharacters(in: .whitespacesAndNewlines))
        objectWillChange.send()
    }

    func setKeepAlive(_ on: Bool) {
        if on { keepAlive.start() } else { keepAlive.stop() }
        keepAliveOn = keepAlive.isRunning
        UserDefaults.standard.set(on, forKey: "keepAlive")
    }

    func resetChat() {
        claude.reset()
        log.removeAll()
    }

    // MARK: - Saatten gelen

    private func handleWatchMessage(_ json: String) {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              obj["t"] as? String == "q",
              let text = obj["text"] as? String else { return }
        let id = obj["id"] as? Int ?? 0

        Task {
            let result = await ask(text)
            let reply: [String: Any] = result.ok
                ? ["t": "a", "id": id, "text": result.text]
                : ["t": "err", "id": id, "text": result.text]
            if let d = try? JSONSerialization.data(withJSONObject: reply),
               let s = String(data: d, encoding: .utf8) {
                link.send(s)
            }
        }
    }

    // MARK: - Ortak soru yolu (saat de, telefondaki test kutusu da bunu kullanır)

    func ask(_ text: String) async -> (ok: Bool, text: String) {
        log.append(LogLine(fromUser: true, text: text))
        busy = true
        defer { busy = false }

        claude.apiKey = Keychain.load("apiKey") ?? ""
        claude.model = model
        do {
            let answer = try await claude.ask(text)
            log.append(LogLine(fromUser: false, text: answer))
            return (true, answer)
        } catch {
            let msg = "Hata: " + error.localizedDescription
            log.append(LogLine(fromUser: false, text: msg))
            return (false, msg)
        }
    }
}
