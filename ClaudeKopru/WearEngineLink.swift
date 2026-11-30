import Foundation

// =====================================================================
// AŞAMA 2: GERÇEK SAAT BAĞLANTISI (Wear Engine iOS SDK)
//
// Bu dosya, Huawei'nin WearEngineSDK framework'ü projeye eklenene kadar
// derlenmez (#if canImport). Böylece SDK yokken de uygulama derleniyor.
//
// SDK eklenince yapılacaklar:
//   1. Huawei'den indirilen framework'ü Frameworks/ klasörüne koy,
//      project.yml'e dependency olarak ekle.
//   2. Aşağıdaki modül adını SDK'daki gerçek adla eşleştir.
//   3. "SDK gelince doğrula" notlu satırları SDK başlık dosyalarına göre düzelt.
//   4. Bridge.swift içinde PlaceholderLink() yerine WearEngineLink() kullan.
// =====================================================================

#if canImport(WearEngineSDK)
import WearEngineSDK

final class WearEngineLink: WatchLink {
    var onMessage: ((String) -> Void)?
    var onStatus: ((String) -> Void)?

    // Saat uygulamasının paket adı (DevEco projesindeki bundle name)
    private let watchPkg = "com.example.claudesaat"
    // Bu iPhone uygulamasının paket adı
    private let phonePkg = "com.ilirya.claudekopru"
    // iOS'ta parmak izi serbest metin, saattekiyle aynı olmalı
    private let fingerprint = "claude-saat"

    /// iOS'ta tek mesaj en fazla 1 KB. JSON sarmalayıcısına yer bırakıyoruz.
    private let maxChunkBytes = 700

    private var device: WESDevice?          // SDK gelince doğrula: cihaz tipi adı
    private let p2p = HiWear.getP2PClient()

    private lazy var watchInfo: WESIdentityInfo = {
        let i = WESIdentityInfo()
        i.mPackageName = watchPkg
        i.mFingerPrint = fingerprint
        return i
    }()

    private lazy var phoneInfo: WESIdentityInfo = {
        let i = WESIdentityInfo()
        i.mPackageName = phonePkg
        i.mFingerPrint = fingerprint
        return i
    }()

    func start() {
        onStatus?("Saat aranıyor...")
        // SDK gelince doğrula: izin isteme ve bağlı cihazı bulma API adları.
        HiWear.getAuthClient().requestPermission([.deviceManager]) { [weak self] granted in
            guard let self else { return }
            guard granted else {
                self.onStatus?("Huawei Health izni verilmedi")
                return
            }
            HiWear.getDeviceClient().getBondedDevices { [weak self] devices in
                guard let self else { return }
                guard let d = devices?.first(where: { $0.isConnected }) ?? devices?.first else {
                    self.onStatus?("Bağlı saat bulunamadı")
                    return
                }
                self.device = d
                self.register(d)
            }
        }
    }

    private func register(_ d: WESDevice) {
        p2p.registerReceiver(d, srcInfo: watchInfo, destInfo: phoneInfo) { [weak self] status, message in
            guard let self else { return }
            guard status == .WESErrorCodeSuccess else {
                self.onStatus?("Saat dinlenemiyor (kod \(status.rawValue))")
                return
            }
            guard let message else {
                self.onStatus?("Saat bağlı ✓")
                return
            }
            // SDK gelince doğrula: gelen verinin özellik adı
            if let data = message.data, let text = String(data: data, encoding: .utf8) {
                self.onMessage?(text)
            }
        }
    }

    func send(_ json: String) {
        guard let d = device else { return }

        // Kısa ise tek parça
        if json.utf8.count <= maxChunkBytes {
            raw(json, to: d)
            return
        }

        // Uzun cevabı parçalara böl: {"t":"p","id":..,"i":..,"n":..,"x":"..."}
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let text = obj["text"] as? String else { return }
        let id = obj["id"] as? Int ?? 0

        var chunks: [String] = []
        var current = ""
        for ch in text {
            if (current + String(ch)).utf8.count > maxChunkBytes - 80 {
                chunks.append(current)
                current = ""
            }
            current.append(ch)
        }
        if !current.isEmpty { chunks.append(current) }

        for (i, part) in chunks.enumerated() {
            let p: [String: Any] = ["t": "p", "id": id, "i": i, "n": chunks.count, "x": part]
            if let pd = try? JSONSerialization.data(withJSONObject: p),
               let ps = String(data: pd, encoding: .utf8) {
                raw(ps, to: d)
            }
        }
    }

    private func raw(_ s: String, to d: WESDevice) {
        let message = WESP2PMessage()
        message.type = WESP2PMessageType.data
        let payload = WESP2PData()
        payload.isTLVFormat = false
        payload.payloadData = Data(s.utf8)
        message.p2pData = payload
        p2p.send(d, message: message, srcInfo: phoneInfo, destInfo: watchInfo) { [weak self] status, _ in
            if status != .WESErrorCodeCommSuccess {
                self?.onStatus?("Saate gönderilemedi (kod \(status.rawValue))")
            }
        }
    }
}
#endif
