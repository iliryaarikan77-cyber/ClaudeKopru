import SwiftUI

struct ContentView: View {
    @EnvironmentObject var bridge: Bridge
    @State private var input = ""
    @State private var keyInput = ""
    @State private var showSettings = false

    private let accent = Color(red: 0.85, green: 0.47, blue: 0.34)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                statusBar

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            if bridge.log.isEmpty {
                                Text("Saatten gelen sorular ve Claude'un cevapları burada görünecek.\n\nŞimdilik aşağıdaki kutudan yazarak Claude bağlantısını test edebilirsin.")
                                    .foregroundStyle(.secondary)
                                    .padding(.top, 40)
                            }
                            ForEach(bridge.log) { line in
                                HStack {
                                    if line.fromUser { Spacer(minLength: 40) }
                                    Text(line.text)
                                        .padding(10)
                                        .background(line.fromUser ? accent.opacity(0.25) : Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    if !line.fromUser { Spacer(minLength: 40) }
                                }
                                .id(line.id)
                            }
                            if bridge.busy {
                                ProgressView().padding(.leading, 8)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: bridge.log.count) { _ in
                        if let last = bridge.log.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                inputBar
            }
            .navigationTitle("Claude Köprü")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Temizle") { bridge.resetChat() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
            }
            .sheet(isPresented: $showSettings) { settings }
            .onAppear { if !bridge.hasKey { showSettings = true } }
        }
        .tint(accent)
    }

    private var statusBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(bridge.watchStatus, systemImage: "applewatch.radiowaves.left.and.right")
            Label(bridge.keepAliveOn ? "Arka planda açık kalıyor" : "Arka planda kapanabilir",
                  systemImage: bridge.keepAliveOn ? "bolt.fill" : "bolt.slash")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemGroupedBackground))
    }

    private var inputBar: some View {
        HStack {
            TextField("Test sorusu yaz...", text: $input, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)
            Button {
                let q = input.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !q.isEmpty else { return }
                input = ""
                Task { _ = await bridge.ask(q) }
            } label: {
                Image(systemName: "arrow.up.circle.fill").font(.title)
            }
            .disabled(bridge.busy)
        }
        .padding()
    }

    private var settings: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(bridge.hasKey ? "Kayıtlı (değiştirmek için yaz)" : "sk-ant-...", text: $keyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Anahtarı kaydet") {
                        bridge.saveKey(keyInput)
                        keyInput = ""
                    }
                    .disabled(keyInput.isEmpty)
                } header: {
                    Text("Claude API anahtarı")
                } footer: {
                    Text("console.anthropic.com adresinden alınır. Telefonun Keychain'inde saklanır, başka yere gönderilmez.")
                }

                Section("Model") {
                    Picker("Model", selection: $bridge.model) {
                        Text("Haiku 5.5 (hızlı, ucuz)").tag("claude-haiku-5-5")
                        Text("Sonnet 5.5 (daha akıllı)").tag("claude-sonnet-5-5")
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    Toggle("Arka planda açık tut", isOn: Binding(
                        get: { bridge.keepAliveOn },
                        set: { bridge.setKeepAlive($0) }
                    ))
                } footer: {
                    Text("Saat, telefondaki uygulamayı kendisi açamıyor. Bu ayar sessiz bir ses çalarak uygulamanın kapanmasını engeller. Pili biraz daha hızlı tüketir.")
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { showSettings = false }
                }
            }
        }
    }
}
