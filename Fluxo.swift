import SwiftUI
import AppKit

@main
struct Fluxo: App {
    var body: some Scene {
        Window("Fluxo", id: "main") {
            ContentView()
        }.windowResizability(.contentSize)
    }
}

struct Options {
    var link = ""
    var audio = false
    var videoFormat = "MP4"
    var audioFormat = "MP3"
    var height = 0
    var playlist = false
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
                    "-o", (playlist ? "%(playlist_title|Playlist).80s/%(playlist_index)03d - " : "") + (audio ? "Áudio - " : "") + "%(title).120s [%(id).32s] - \(audio ? audioFormat : videoFormat).%(ext)s"]
        if !playlist { args += ["--playlist-items","1"] }
        if audio {
            args += ["-f","ba/b","-x","--audio-format",audioFormat.lowercased(),"--audio-quality","0"]
        } else {
            let cap = height == 0 ? "" : "[height<=?\(height)]"
            let ext = videoFormat.lowercased()
            args += ["-f","bv*\(cap)+ba/b\(cap)", "--merge-output-format",ext,"--recode-video",ext]
            if ext == "mp4" { args += ["--postprocessor-args","VideoConvertor+ffmpeg_o:-c:v h264_videotoolbox -b:v 8M -c:a aac","-S","res,vcodec:h264,acodec:aac"] }
        }
        return args + ["--", address]
    }
}

final class Transfer: ObservableObject {
    @Published var running = false
    @Published var message = ""
    @Published var fraction: Double?
    @Published var file: URL?
    @Published var failed = false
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
        failed = false
        cancelled = false
        file = nil
        count = 0
        errorText = ""
        fraction = nil
        message = "Consultando o site…"
        do { try p.run() } catch {
            failed = true
            message = error.localizedDescription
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
            p.waitUntilExit()
            DispatchQueue.main.async {
                self.running = false
                self.failed = !self.cancelled && (p.terminationStatus != 0 || self.count == 0)
                if self.cancelled { self.message = "Download cancelado." }
                else if self.failed {
                    self.message = self.errorText.isEmpty ? "Não foi possível baixar. Confira o link e a resolução." : self.errorText
                } else {
                    self.message = self.count == 1 ? "Download concluído" : "\(self.count) downloads concluídos"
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
            if fraction == 1 { fraction = nil }
        } else if line.hasPrefix("FILE:") {
            count += 1
            file = URL(fileURLWithPath: String(line.dropFirst(5)))
        } else if line.hasPrefix("ERROR:") {
            errorText = String(line.dropFirst(6))
            if line.contains("Requested format") { errorText = "Formato indisponível. Tente a melhor resolução ou outro formato." }
        }
    }
}

struct ContentView: View {
    @State private var options = Options()
    @StateObject private var transfer = Transfer()
    @FocusState private var editing: Bool

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Novo download").font(.title.bold())
                    Text("Cole o link de um vídeo ou de uma playlist.").foregroundStyle(.secondary)
                }
                Spacer()
            }
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "link").foregroundStyle(.secondary)
                    TextField("https://…", text: $options.link).textFieldStyle(.plain).focused($editing)
                    if !options.link.isEmpty {
                        Button { options.link = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain).foregroundStyle(.secondary).help("Limpar link")
                    }
                    Button("Colar") {
                        options.link = NSPasteboard.general.string(forType: .string) ?? ""
                        editing = true
                    }
                }.padding(10).background(.background, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(editing ? Color.accentColor : Color.secondary.opacity(0.25)))
                Picker("Conteúdo", selection: $options.audio) {
                    Label("Vídeo", systemImage: "video").tag(false)
                    Label("Só áudio", systemImage: "waveform").tag(true)
                }.labelsHidden().pickerStyle(.segmented).controlSize(.large)
                VStack(spacing: 12) {
                    HStack {
                        Label("Formato", systemImage: "doc").frame(maxWidth: .infinity, alignment: .leading)
                        Picker("Formato", selection: options.audio ? $options.audioFormat : $options.videoFormat) {
                            ForEach(options.audio ? ["MP3","M4A","WAV","FLAC"] : ["MP4","MKV","WebM"], id: \.self) { Text($0) }
                        }.labelsHidden().frame(width: 165, alignment: .trailing)
                    }
                    if !options.audio {
                        Divider()
                        HStack {
                            Label("Resolução máxima", systemImage: "display")
                            Spacer()
                            Picker("Resolução", selection: $options.height) {
                                Text("Melhor disponível").tag(0)
                                ForEach([2160,1440,1080,720,480,360], id: \.self) { Text(String($0) + "p").tag($0) }
                            }.labelsHidden().frame(width: 165, alignment: .trailing)
                        }
                    }
                    Divider()
                    Toggle(isOn: $options.playlist) {
                        Label("Baixar playlist inteira", systemImage: "list.bullet.rectangle")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.toggleStyle(.switch)
                    Divider()
                    HStack {
                        Label(options.folder.lastPathComponent, systemImage: "folder").lineLimit(1).help(options.folder.path)
                        Spacer()
                        Button("Alterar…") {
                            let panel = NSOpenPanel()
                            panel.canChooseDirectories = true
                            panel.canChooseFiles = false
                            panel.directoryURL = options.folder
                            if panel.runModal() == .OK, let url = panel.url { options.folder = url }
                        }
                    }
                }.padding(16).background(.background, in: RoundedRectangle(cornerRadius: 14))
            }.disabled(transfer.running)
            if transfer.running {
                Text(transfer.message).lineLimit(1)
                ProgressView(value: transfer.fraction).progressViewStyle(.linear)
                Button("Cancelar") { transfer.cancel() }.keyboardShortcut(.cancelAction)
            } else {
                if !transfer.message.isEmpty {
                    HStack {
                        Text(transfer.message).lineLimit(3).help(transfer.message).textSelection(.enabled)
                            .foregroundStyle(transfer.failed ? Color.red : Color.secondary)
                        if let file = transfer.file {
                            Spacer()
                            Button("Mostrar no Finder") { NSWorkspace.shared.activateFileViewerSelecting([file]) }
                        }
                    }
                }
                Button { transfer.start(options) } label: {
                    Label(options.playlist ? "Baixar playlist" : options.audio ? "Baixar áudio" : "Baixar vídeo",
                          systemImage: "arrow.down.circle.fill").frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
                    .disabled(!options.valid)
            }
        }.padding(26).frame(width: 510).background(Color(nsColor: .windowBackgroundColor))
            .onDisappear { transfer.cancel() }
    }
}
