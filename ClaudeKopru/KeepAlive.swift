import AVFoundation

/// iOS arka plandaki uygulamaları birkaç saniye içinde dondurur.
/// Saat, telefondaki uygulamayı kendisi uyandıramadığı için köprünün
/// sürekli ayakta kalması gerekiyor: sessiz bir ses döngüsü çalarak
/// uygulamayı "müzik çalıyor" durumunda tutuyoruz.
/// (Sideloadly ile yüklendiği için App Store kuralı yok. Pil biraz daha hızlı biter.)
final class KeepAlive {
    private var player: AVAudioPlayer?

    var isRunning: Bool { player?.isPlaying ?? false }

    func start() {
        do {
            let session = AVAudioSession.sharedInstance()
            // mixWithOthers: kullanıcının müziğini kesmez
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)

            let p = try AVAudioPlayer(data: KeepAlive.silentWav(seconds: 2))
            p.numberOfLoops = -1
            p.volume = 0
            p.play()
            player = p
        } catch {
            print("KeepAlive hata: \(error)")
        }
    }

    func stop() {
        player?.stop()
        player = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Bellekte sessiz bir WAV dosyası üretir (8 kHz, 16 bit, mono).
    static func silentWav(seconds: Int) -> Data {
        let sampleRate: UInt32 = 8000
        let dataSize = UInt32(seconds) * sampleRate * 2
        var d = Data()
        func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
        func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
        d.append("RIFF".data(using: .ascii)!); u32(36 + dataSize)
        d.append("WAVE".data(using: .ascii)!)
        d.append("fmt ".data(using: .ascii)!); u32(16); u16(1); u16(1)
        u32(sampleRate); u32(sampleRate * 2); u16(2); u16(16)
        d.append("data".data(using: .ascii)!); u32(dataSize)
        d.append(Data(count: Int(dataSize)))
        return d
    }
}
