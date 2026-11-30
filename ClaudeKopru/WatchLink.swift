import Foundation

/// Saatle haberleşme katmanı. Mesaj biçimi saat tarafındaki bridge.js ile aynı:
///   saat -> telefon : {"t":"q","id":1,"text":"soru"}
///   telefon -> saat : {"t":"a","id":1,"text":"cevap"}  ya da  {"t":"err","id":1,"text":"..."}
protocol WatchLink: AnyObject {
    /// Saatten bir mesaj gelince çağrılır (JSON metni).
    var onMessage: ((String) -> Void)? { get set }
    /// Bağlantı durumu değişince çağrılır (ekranda göstermek için).
    var onStatus: ((String) -> Void)? { get set }
    func start()
    func send(_ json: String)
}

/// Wear Engine SDK'sı eklenene kadar kullanılan boş bağlantı.
/// AŞAMA 2: Huawei'den indirilen WearEngineSDK.framework projeye eklenince
/// bunun yerine WearEngineLink yazılacak (P2P registerReceiver + send).
final class PlaceholderLink: WatchLink {
    var onMessage: ((String) -> Void)?
    var onStatus: ((String) -> Void)?

    func start() {
        onStatus?("Saat bağlantısı henüz yok (Wear Engine SDK bekleniyor)")
    }

    func send(_ json: String) {
        // Şimdilik hiçbir yere gitmiyor.
    }
}
