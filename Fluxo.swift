import SwiftUI
import AppKit

@main
struct Fluxo: App {
    var body: some Scene {
        Window("Fluxo", id: "main") {
            ContentView()
        }.windowResizability(.contentSize)
        Settings { FluxoSettings() }
    }
}

struct Options {
    static let audioFormats = ["MP3","M4A","WAV","FLAC","Opus"]
    static let videoFormats = ["MP4","MOV","MKV","WebM","AVI"]
    var link = ""
    var audio = false
    var videoFormat = "MP4"
    var audioFormat = "MP3"
    var height = 0
    var singleOnly = false
    var detectedPlaylist: Bool {
        guard let parts = URLComponents(string: address),
              let host = parts.host?.lowercased(),
              ["youtube.com","youtube-nocookie.com","youtu.be"].contains(where: { host == $0 || host.hasSuffix("." + $0) })
        else { return false }
        return parts.queryItems?.contains { $0.name == "list" && !($0.value ?? "").isEmpty } == true
    }
    var playlist: Bool { detectedPlaylist && !singleOnly }
    var folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]

    var address: String { link.trimmingCharacters(in: .whitespacesAndNewlines) }
    var valid: Bool {
        guard let url = URL(string: address), let host = url.host, !host.isEmpty else { return false }
        return ["https","http"].contains(url.scheme?.lowercased() ?? "")
    }

    func arguments(_ bin: String) -> [String] {
        var args = ["--ignore-config", "--no-plugin-dirs", "--ffmpeg-location", bin,
                    "--js-runtimes", "deno:" + bin + "/deno", "--newline", "--no-overwrites",
                    "--no-simulate", "--progress", "--progress-delta", "0.4",
                    "--print", "before_dl:TITLE: %(playlist_index&{} · |)s%(title)s",
                    "--progress-template", "download:RATE:%(progress._percent_str)s",
                    "--print", "after_move:FILE:%(filepath)s",
                    playlist ? "--yes-playlist" : "--no-playlist",
                    "-P", folder.path.replacingOccurrences(of: "%", with: "%%"),
                    "-o", (playlist ? "%(playlist_title|Playlist).80s/%(playlist_index)03d - " : "") + (audio ? tr("Áudio") + " - " : "") + "%(title).120s [%(id).32s] - \(audio ? audioFormat : videoFormat).%(ext)s"]
        if !playlist { args += ["--playlist-items","1"] }
        if audio {
            args += ["-f","ba/b","-x","--audio-format",audioFormat.lowercased(),"--audio-quality","0"]
        } else {
            let cap = height == 0 ? "" : "[height<=?\(height)]"
            let ext = videoFormat.lowercased()
            args += ["-f","bv*\(cap)+ba/b\(cap)", "--merge-output-format",["mov","avi"].contains(ext) ? "mkv" : ext,"--recode-video",ext]
            if ext == "avi" { args += ["--postprocessor-args","VideoConvertor+ffmpeg_o:-c:v mpeg4 -q:v 3 -c:a libmp3lame"] }
            if ext == "mp4" || ext == "mov" { args += ["--postprocessor-args","VideoConvertor+ffmpeg_o:-c:v h264_videotoolbox -b:v 8M -c:a aac","-S","res,vcodec:h264,acodec:aac"] }
        }
        return args + ["--", address]
    }
}

struct Download: Codable, Identifiable {
    let file: URL
    let date: Date
    var id: URL { file }
}

final class Transfer: ObservableObject {
    @Published var history: [Download] = {
        guard let data = UserDefaults.standard.data(forKey: "downloads") else { return [] }
        return (try? JSONDecoder().decode([Download].self, from: data)) ?? []
    }() {
        didSet {
            if let data = try? JSONEncoder().encode(history) {
                UserDefaults.standard.set(data, forKey: "downloads")
            }
        }
    }
    @Published var running = false
    @Published var message = ""
    @Published var fraction: Double?
    @Published var file: URL?
    @Published var failure: DownloadFailure?
    private var process: Process?
    private var cancelled = false
    private var count = 0
    private var errorText = ""

    func cancel() {
        cancelled = true
        if let p = process, p.isRunning { p.interrupt() }
    }

    func start(_ options: Options) {
        guard !running, options.valid else { return }
        let bin = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers")
        let p = Process(), pipe = Pipe()
        p.executableURL = bin.appendingPathComponent("yt-dlp")
        p.arguments = options.arguments(bin.path)
        p.standardOutput = pipe
        p.standardError = pipe
        p.standardInput = FileHandle.nullDevice
        process = p
        failure = nil
        cancelled = false
        file = nil
        count = 0
        errorText = ""
        fraction = nil
        message = tr("Consultando o site…")
        do { try p.run() } catch {
            process = nil
            message = ""
            failure = DownloadFailure("launch-failed", options:options)
            return
        }
        running = true
        DispatchQueue.global(qos: .userInitiated).async {
            var buffer = Data()
            let reader = pipe.fileHandleForReading
            while true {
                let chunk = reader.availableData
                if chunk.isEmpty { break }
                buffer.append(chunk)
                while let index = buffer.firstIndex(of: 10) {
                    let line = String(decoding: buffer[..<index], as: UTF8.self)
                    buffer.removeSubrange(...index)
                    DispatchQueue.main.async { self.consume(line) }
                }
            }
            if !buffer.isEmpty {
                let last = String(decoding:buffer,as:UTF8.self)
                DispatchQueue.main.async { self.consume(last) }
            }
            p.waitUntilExit()
            DispatchQueue.main.async {
                self.running = false
                if self.cancelled { self.message = tr("Download cancelado.") }
                else if p.terminationStatus != 0 || self.count == 0 || !self.errorText.isEmpty {
                    self.message = self.count > 0 ? tr("Download parcial") : ""
                    self.failure = DownloadFailure(self.errorText, options:options, completed:self.count, status:p.terminationStatus)
                } else {
                    self.message = self.count == 1 ? tr("Download concluído") : "\(self.count) " + tr("downloads concluídos")
                }
                self.process = nil
            }
        }
    }

    private func consume(_ line: String) {
        if line.hasPrefix("TITLE:") {
            fraction = nil
            message = String(line.dropFirst(6))
        } else if line.hasPrefix("RATE:") {
            fraction = Double(line.dropFirst(5).trimmingCharacters(in: CharacterSet(charactersIn: " %\r"))).map { min(1, max(0, $0 / 100)) }

        } else if line.hasPrefix("FILE:") {
            count += 1
            let path = URL(fileURLWithPath: String(line.dropFirst(5)))
            file = path
            if UserDefaults.standard.object(forKey:"saveHistory") as? Bool != false, FileManager.default.fileExists(atPath: path.path) {
                history = [Download(file: path, date: Date())] + history.filter { $0.file != path }
            }
        } else if line.hasPrefix("ERROR:") {
            errorText = String(line.dropFirst(6))

        }
    }
}

struct ContentView: View {
    @AppStorage("appLanguage") private var language = "system"
    @AppStorage("defaultFolder") private var folder = ""
    @AppStorage("defaultVideo") private var video = "MP4"
    @AppStorage("defaultAudio") private var audio = "MP3"
    @AppStorage("automaticPreview") private var automatic = true
    @State private var options = Options()
    @StateObject private var preview = PreviewLoader()
    @StateObject private var transfer = Transfer()
    @State private var showingHistory = false
    @State private var confirmClear = false
    @FocusState private var editing: Bool

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing:12) {
                SlidingChoice(value: $showingHistory, name: tr("Aba"), first: tr("Novo download"), second: tr("Histórico"), firstIcon: "arrow.down.circle", secondIcon: "clock")
                SettingsLink {
                    Image(systemName:"gearshape").font(.system(size:17)).frame(width:28,height:28)
                }.buttonBorderShape(.circle).help(tr("Configurações"))
                    .accessibilityLabel(tr("Configurações"))
            }
            // Let the form size the window even when the history is visible.
            downloadPane
                .opacity(showingHistory ? 0 : 1)
                .disabled(showingHistory)
                .allowsHitTesting(!showingHistory)
                .accessibilityHidden(showingHistory)
                .overlay {
                    if showingHistory {
                        VStack(spacing: 16) { historyPane }
                    }
                }
        }.padding(26).frame(width: 510).background(Color(nsColor: .windowBackgroundColor))
            .disabled(transfer.failure != nil)
            .accessibilityHidden(transfer.failure != nil)
            .overlay {
                if let failure = transfer.failure {
                    ZStack {
                        Color.black.opacity(0.22).ignoresSafeArea()
                        FailureAlert(failure:failure) {
                            showingHistory = false
                            transfer.start(failure.options)
                        } close: {
                            transfer.failure = nil
                        }.id(failure.id).id(language)
                    }
                }
            }
            .glassControls()
            .environment(\.locale, Locale(identifier: language == "system" ? Locale.current.identifier : language))
            .onChange(of: folder, initial:true) {
                options.folder = folder.isEmpty ? Options().folder : URL(fileURLWithPath:folder)
            }
            .onChange(of: video, initial:true) { options.videoFormat = video }
            .onChange(of: audio, initial:true) { options.audioFormat = audio }
            .onChange(of: automatic) {
                if automatic && !transfer.running { preview.load(options) }
                else { preview.stop(); preview.info = nil; preview.failed = false }
            }
            .onChange(of: language) {
                if !transfer.running { transfer.message = "" }
            }
            .onChange(of: options.address + (options.playlist ? "#playlist" : "#single")) {
                options.height = 0
                transfer.message = ""
                if automatic { preview.load(options) }
                else { preview.stop(); preview.info = nil; preview.failed = false }
            }
            .onDisappear { preview.stop(); transfer.cancel() }
    }

    private var downloadPane: some View {
        VStack(spacing: 18) {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "link").foregroundStyle(.secondary)
                    TextField(tr("Link do vídeo ou da playlist"), text: $options.link).textFieldStyle(.plain).focused($editing)
                        .onChange(of: options.link) { options.singleOnly = false }
                    if !options.link.isEmpty {
                        Button { options.link = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain).foregroundStyle(.secondary).help(tr("Limpar link"))
                    }
                    Button(tr("Colar")) {
                        options.link = NSPasteboard.general.string(forType: .string) ?? ""
                        editing = true
                    }
                }.padding(10).background(.background, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(editing ? Color.accentColor : Color.secondary.opacity(0.25)))
                if let info = preview.info {
                    MediaCard(info:info,options:options).id(language)
                } else if preview.loading {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text(tr("Buscando prévia e resoluções…")).foregroundStyle(.secondary)
                        Spacer()
                        Button(tr("Pular")) { preview.stop() }
                    }
                } else if preview.failed {
                    HStack {
                        Text(tr("Prévia indisponível. Você ainda pode baixar.")).foregroundStyle(.secondary)
                        Spacer()
                        Button(tr("Tentar de novo")) { preview.load(options) }
                    }
                }
                if !automatic && options.valid && preview.info == nil && !preview.loading && !preview.failed {
                    Button(tr("Buscar prévia")) { preview.load(options) }
                }
                SlidingChoice(value: $options.audio, name: tr("Conteúdo"), first: tr("Vídeo"), second: tr("Áudio"), firstIcon: "video", secondIcon: "waveform")
                VStack(spacing: 12) {
                    HStack {
                        Label(tr("Formato"), systemImage: "doc").frame(maxWidth: .infinity, alignment: .leading)
                        Picker(tr("Formato"), selection: options.audio ? $options.audioFormat : $options.videoFormat) {
                            ForEach(options.audio ? Options.audioFormats : Options.videoFormats, id: \.self) { Text($0) }
                        }.labelsHidden().frame(width: 165, alignment: .trailing)
                    }
                    if options.audio {
                        Spacer(minLength: 0)
                    } else {
                        Divider()
                        HStack {
                            Label(tr("Resolução máxima"), systemImage: "display").fixedSize()
                            Spacer()
                            Picker(tr("Resolução"), selection: $options.height) {
                                Text(preview.info?.heights.first.map { tr("Melhor") + " · " + String($0) + "p" } ?? tr("Melhor disponível")).tag(0)
                                ForEach(preview.info?.heights ?? [2160,1440,1080,720,480,360], id: \.self) { height in
                                    let size = preview.info?.estimate(height:height,format:options.videoFormat)
                                    Text(String(height) + "p" + (size.map { "  ·  " + $0 } ?? "")).tag(height)
                                }
                            }.labelsHidden().fixedSize().disabled(preview.loading)
                        }
                    }
                    Divider()
                    if options.audio { Spacer(minLength: 0) }
                    if options.detectedPlaylist {
                        HStack {
                            Label(tr("Playlist detectada"), systemImage: "list.bullet.rectangle")
                            Spacer()
                            Picker(tr("Itens"), selection: $options.singleOnly) {
                                Text(tr("Playlist inteira")).tag(false)
                                Text(tr("Só um vídeo")).tag(true)
                            }.labelsHidden().fixedSize()
                        }
                        Divider()
                    }
                    HStack {
                        Label(options.folder.lastPathComponent, systemImage: "folder").lineLimit(1).help(options.folder.path)
                        Spacer()
                        Button(tr("Alterar…")) {
                            let panel = NSOpenPanel()
                            panel.canChooseDirectories = true
                            panel.canChooseFiles = false
                            panel.directoryURL = options.folder
                            if panel.runModal() == .OK, let url = panel.url { options.folder = url }
                        }
                    }
                }
                .frame(height: options.detectedPlaylist ? 179 : 130)
                .padding(16).background(.background, in: RoundedRectangle(cornerRadius: 14))
            }.disabled(transfer.running)
            if !transfer.message.isEmpty {
                HStack {
                    Text(transfer.message).lineLimit(transfer.running ? 1 : 3).help(transfer.message).textSelection(.enabled)
                        .foregroundStyle(.secondary)
                    if !transfer.running, let file = transfer.file {
                        Spacer()
                        Button(tr("Mostrar no Finder")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
                    }
                }
            }
            DownloadButton(options: options, transfer: transfer).id(language).disabled(preview.loading)
        }
    }

    @ViewBuilder private var historyPane: some View {
        if transfer.history.isEmpty {
            ContentUnavailableView(tr("Nenhum download"), systemImage: "clock.arrow.circlepath",
                                   description: Text(tr("Os arquivos baixados aparecerão aqui.")))
                .frame(height: 280)
        } else {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(transfer.history) { item in
                        HStack(spacing: 12) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: item.file.path))
                                .resizable().frame(width: 32, height: 32)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.file.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                    .help(item.file.path)
                                Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if FileManager.default.fileExists(atPath: item.file.path) {
                                Button { NSWorkspace.shared.activateFileViewerSelecting([item.file]) }
                                label: { Image(systemName: "magnifyingglass") }
                                    .help(tr("Mostrar no Finder"))
                            } else {
                                Text(tr("Ausente")).foregroundStyle(.secondary)
                            }
                            Button { transfer.history.removeAll { $0.id == item.id } }
                            label: { Image(systemName: "xmark") }.help(tr("Remover do histórico"))
                        }
                        Divider()
                    }
                }.padding(14)
            }.frame(maxHeight: .infinity).background(.background, in: RoundedRectangle(cornerRadius: 14))
            Button(tr("Limpar histórico…")) { confirmClear = true }
                .alert(tr("Limpar histórico?"), isPresented: $confirmClear) {
                    Button(tr("Cancelar"), role: .cancel) {}
                    Button(tr("Limpar"), role: .destructive) { transfer.history = [] }
                } message: { Text(tr("Os arquivos continuarão no Mac.")) }
        }
    }
}

struct DownloadButton: View {
    let options: Options
    @ObservedObject var transfer: Transfer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var title: String {
        if !transfer.running { return tr("Baixar") }
        guard let value = transfer.fraction else { return tr("Preparando…") }
        return value >= 1 ? tr("Finalizando…") : "\(Int(value * 100))%"
    }

    @ViewBuilder private var glass: some View {
        if #available(macOS 26, *) {
            Capsule().fill(.clear).glassEffect(.regular.interactive(), in: .capsule)
        } else {
            Capsule().fill(.ultraThinMaterial)
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Button { transfer.start(options) } label: {
                ZStack {
                    glass
                    GeometryReader { proxy in
                        let length = transfer.running ? transfer.fraction ?? 0 : 1
                        Capsule().fill(LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing))
                            .frame(width: proxy.size.width * length)
                            .opacity(transfer.running ? 0.68 : options.valid ? 0.96 : 0.22)
                            .animation(reduceMotion ? nil : .easeInOut(duration: 0.32), value: length)
                    }
                    Capsule().fill(LinearGradient(colors: [.white.opacity(0.24), .clear, .black.opacity(0.05)],
                                                  startPoint: .top, endPoint: .bottom))
                    Capsule().strokeBorder(.white.opacity(0.35))
                    HStack {
                        if transfer.running && (transfer.fraction == nil || transfer.fraction == 1) {
                            ProgressView().controlSize(.small)
                        }
                        Text(title).monospacedDigit().contentTransition(.numericText())
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: title)
                    }.font(.system(size: transfer.running ? 13 * 1.4 : 19, weight: .semibold, design: .rounded)).foregroundStyle(transfer.running || !options.valid ? Color.primary : .white)
                }.frame(height: 42 * 1.4).contentShape(Capsule())
            }.buttonStyle(.plain).keyboardShortcut(.defaultAction)
                .disabled(!options.valid)
                .allowsHitTesting(!transfer.running)
            if transfer.running {
                Button { transfer.cancel() } label: {
                    Image(systemName: "xmark").frame(width: 28, height: 28)
                }.buttonBorderShape(.circle).help(tr("Cancelar")).keyboardShortcut(.cancelAction)
                    .transition(.scale.combined(with: .opacity))
            }
        }.animation(reduceMotion ? nil : .spring(duration: 0.42), value: transfer.running)
    }
}

private extension View {
    @ViewBuilder func glassControls() -> some View {
        if #available(macOS 26, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}
