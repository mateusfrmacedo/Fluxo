import SwiftUI
import CryptoKit

struct Release: Decodable {
    struct Asset: Decodable {
        let name: String
        let digest: String?
        let browser_download_url: URL
    }
    let tag_name: String
    let assets: [Asset]
    var version: String { String(tag_name.dropFirst()) }

    func newer(than current: String) -> Bool {
        tag_name.range(of: #"^v[0-9]+\.[0-9]+\.[0-9]+$"#, options:.regularExpression) != nil &&
        version.compare(current, options:.numeric) == .orderedDescending
    }

    static func latest() async throws -> Release {
        let endpoint = URL(string:"https://api.github.com/repos/mateusfrmacedo/Fluxo/releases/latest")!
        var request = URLRequest(url:endpoint, cachePolicy:.reloadIgnoringLocalCacheData, timeoutInterval:20)
        request.setValue("Fluxo-macOS",forHTTPHeaderField:"User-Agent")
        let (data,response) = try await URLSession.shared.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Release.self,from:data)
    }

    func verifiedInstaller() async throws -> URL {
        guard let asset = assets.first(where:{ $0.name == "Fluxo.dmg" }),
              asset.browser_download_url.absoluteString == "https://github.com/mateusfrmacedo/Fluxo/releases/download/\(tag_name)/Fluxo.dmg",
              let digest = asset.digest else { throw URLError(.badServerResponse) }
        let (file,response) = try await URLSession.shared.download(from:asset.browser_download_url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let hash = SHA256.hash(data:try Data(contentsOf:file,options:.mappedIfSafe))
            .map { String(format:"%02x",$0) }.joined()
        guard digest == "sha256:" + hash else { throw URLError(.cannotDecodeContentData) }
        let target = FileManager.default.temporaryDirectory.appendingPathComponent("Fluxo-\(version)-\(UUID().uuidString).dmg")
        try FileManager.default.moveItem(at:file,to:target)
        return target
    }
}

@MainActor final class Updater: ObservableObject {
    let installed = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.0.0"
    @Published var release: Release?
    @Published var busy = false
    @Published var status = ""
    private var installer: URL?

    func check() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        status = "Verificando…"
        release = nil
        installer = nil
        do {
            let result = try await Release.latest()
            if result.newer(than:installed) {
                release = result
                status = "Atualização disponível"
            } else {
                status = "O Fluxo está atualizado."
            }
        } catch { status = "Não foi possível consultar o GitHub." }
    }

    func install() async {
        guard !busy, let release else { return }
        busy = true
        defer { busy = false }
        do {
            status = "Baixando e verificando o DMG…"
            if installer == nil { installer = try await release.verifiedInstaller() }
            guard let installer, NSWorkspace.shared.open(installer) else { throw URLError(.cannotOpenFile) }
            status = "Feche o Fluxo e arraste a nova versão para Aplicativos. Escolha Substituir."
        } catch {
            installer = nil
            status = "Falha ao baixar, verificar ou abrir o instalador."
        }
    }
}

struct FluxoSettings: View {
    @AppStorage("appLanguage") private var language = "system"
    @AppStorage("defaultFolder") private var folder = ""
    @AppStorage("defaultVideo") private var video = "MP4"
    @AppStorage("defaultAudio") private var audio = "MP3"
    @AppStorage("automaticPreview") private var automatic = true
    @AppStorage("saveHistory") private var history = true
    @StateObject private var updater = Updater()

    var body: some View {
        Form {
            Section {
                HStack(spacing:12) {
                    Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:60,height:60)
                    VStack(alignment:.leading,spacing:3) {
                        Text("Fluxo").font(.title2.bold())
                        Text(tr("Versão") + " " + updater.installed).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if updater.busy { ProgressView().controlSize(.small) }
                    if updater.release != nil {
                        Button(tr("Instalar atualização…")) { Task { await updater.install() } }
                            .buttonStyle(.borderedProminent).disabled(updater.busy)
                    } else {
                        Button(tr("Verificar atualizações")) { Task { await updater.check() } }
                            .disabled(updater.busy)
                    }
                }
                if !updater.status.isEmpty {
                    let version = updater.release.map { " · " + $0.version } ?? ""
                    Text(tr(updater.status) + version).font(.callout).fixedSize(horizontal:false,vertical:true)
                }
            }
            Section {
                Picker(tr("Idioma"), selection:$language) {
                    Text(tr("Usar o idioma do Mac")).tag("system")
                    Divider()
                    Text(verbatim:"Português").tag("pt")
                    Text(verbatim:"English").tag("en")
                    Text(verbatim:"Español").tag("es")
                }
                HStack {
                    Text(tr("Pasta padrão"))
                    Spacer()
                    Text(folder.isEmpty ? "Downloads" : URL(fileURLWithPath:folder).lastPathComponent)
                        .foregroundStyle(.secondary).lineLimit(1).help(folder)
                    Button(tr("Alterar…")) {
                        let panel = NSOpenPanel()
                        panel.canChooseDirectories = true
                        panel.canChooseFiles = false
                        panel.directoryURL = folder.isEmpty ? Options().folder : URL(fileURLWithPath:folder)
                        if panel.runModal() == .OK, let url = panel.url { folder = url.path }
                    }
                }
                Picker(tr("Formato de vídeo"), selection:$video) {
                    ForEach(Options.videoFormats,id:\.self) { Text($0) }
                }
                Picker(tr("Formato de áudio"), selection:$audio) {
                    ForEach(Options.audioFormats,id:\.self) { Text($0) }
                }
            }
            Section {
                Toggle(tr("Buscar prévia ao colar o link"),isOn:$automatic)
                Toggle(tr("Salvar novos downloads no histórico"),isOn:$history)
            }.toggleStyle(.switch)
        }.formStyle(.grouped).frame(width:480,height:updater.status.isEmpty ? 385 : 460)
            .navigationTitle(tr("Configurações"))
    }
}
