import SwiftUI

struct MediaInfo: Decodable {
    struct Stream: Decodable {
        let height: Double?
        let vcodec, acodec, ext: String?
        let filesize, filesize_approx, tbr: Double?
        let has_drm: Bool?
        func bytes(_ duration: Double?) -> Double? {
            if let n = filesize ?? filesize_approx, n > 0 { return n }
            guard let seconds = duration, let rate = tbr else { return nil }
            return seconds * rate * 125
        }
    }
    let title: String
    let thumbnail: String?
    let duration: Double?
    let formats: [Stream]?
    let is_live: Bool?
    var time: String {
        if is_live == true { return tr("Ao vivo") }
        guard let duration, duration >= 0, duration < 1e10 else { return tr("Duração indisponível") }
        let t = Int(duration.rounded())
        return t >= 3600 ? String(format:"%d:%02d:%02d", t/3600,t/60%60,t%60) : String(format:"%d:%02d",t/60,t%60)
    }
    var video: [Stream] {
        (formats ?? []).filter { $0.has_drm != true && $0.vcodec != "none" && ($0.height ?? 0) > 0 && ($0.height ?? 0) < 100000 }
    }
    var heights: [Int] { Set(video.compactMap { $0.height.map(Int.init) }).sorted(by: >) }

    func estimate(height: Int, format: String) -> String? {
        guard is_live != true else { return nil }
        let apple = ["MP4","MOV"].contains(format)
        let candidates = video.filter { $0.height == Double(height == 0 ? heights.first ?? 0 : height) }
        guard let stream = (apple ? candidates.last { $0.vcodec?.hasPrefix("avc") == true } : nil) ?? candidates.last,
              var size = stream.bytes(duration) else { return nil }
        if stream.acodec == "none" {
            let audio = (formats ?? []).filter { $0.has_drm != true && $0.vcodec == "none" && $0.acodec != "none" }
            let chosen = (apple ? audio.last { $0.ext == "m4a" } : nil) ?? audio.last
            guard let extra = chosen?.bytes(duration) else { return nil }
            size += extra
        }
        if format == "MOV", stream.ext != "mov", let seconds = duration {
            size = seconds * 8128 * 125
        }
        return Self.readable(size)
    }

    func audioSize(_ format: String) -> String? {
        guard let duration, is_live != true else { return nil }
        let rates = ["WAV":1536.0,"FLAC":900,"MP3":245,"M4A":128,"Opus":128]
        return Self.readable(duration * (rates[format] ?? 128) * 125)
    }

    static func readable(_ size: Double) -> String? {
        guard size > 0, size < Double(Int64.max) else { return nil }
        return "≈ " + ByteCountFormatter.string(fromByteCount:Int64(size), countStyle:.file)
    }
}

@MainActor final class PreviewLoader: ObservableObject {
    @Published var info: MediaInfo?
    @Published var loading = false
    @Published var failed = false
    private var process: Process?
    private var delay: Task<Void, Never>?

    func stop() {
        delay?.cancel()
        if let p = process, p.isRunning { p.terminate() }
        process = nil
        loading = false
    }

    func load(_ options: Options) {
        stop()
        info = nil
        failed = false
        guard options.valid else { return }
        loading = true
        delay = Task {
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            let bin = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers")
            let p = Process(), pipe = Pipe()
            p.executableURL = bin.appendingPathComponent("yt-dlp")
            p.arguments = ["--ignore-config","--no-plugin-dirs","--js-runtimes","deno:" + bin.path + "/deno",
                           "--ffmpeg-location",bin.path,"--no-warnings","--socket-timeout","10","--retries","1",
                           "--extractor-retries","1","--skip-download","--dump-json","--playlist-items","1",
                           options.playlist ? "--yes-playlist" : "--no-playlist","--",options.address]
            p.standardOutput = pipe
            p.standardError = FileHandle.nullDevice
            p.standardInput = FileHandle.nullDevice
            process = p
            do { try p.run() } catch { loading = false; failed = true; process = nil; return }
            DispatchQueue.global(qos:.userInitiated).async {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                p.waitUntilExit()
                let parsed = try? JSONDecoder().decode(MediaInfo.self, from:data)
                DispatchQueue.main.async {
                    guard self.process === p else { return }
                    self.info = parsed
                    self.failed = parsed == nil
                    self.loading = false
                    self.process = nil
                }
            }
            try? await Task.sleep(for:.seconds(35))
            if self.process === p { self.stop(); self.failed = true }
        }
    }
}

struct MediaCard: View {
    let info: MediaInfo
    let options: Options

    var body: some View {
        HStack(spacing: 14) {
            AsyncImage(url: info.thumbnail.flatMap { URL(string:$0) }.flatMap {
                ["https","http"].contains($0.scheme ?? "") ? $0 : nil
            }) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    ZStack {
                        Color.secondary.opacity(0.12)
                        Image(systemName:"film").font(.title).foregroundStyle(.secondary)
                    }
                }
            }.frame(width:136,height:78).clipShape(RoundedRectangle(cornerRadius:12))
            VStack(alignment:.leading,spacing:5) {
                if options.playlist {
                    Text(tr("Primeiro item da playlist")).font(.caption).foregroundStyle(.secondary)
                }
                Text(info.title).font(.headline).lineLimit(2).help(info.title)
                HStack(spacing:8) {
                    Label(info.time,systemImage:"clock")
                    let size = options.audio ? info.audioSize(options.audioFormat) : info.estimate(height:options.height,format:options.videoFormat)
                    Text(size ?? tr("Tamanho indisponível"))
                        .help(tr("Estimativa por item. A conversão pode alterar o tamanho final."))
                }.font(.callout).foregroundStyle(.secondary)
            }
            Spacer(minLength:0)
        }
    }
}

struct SlidingChoice: View {
    @Binding var value: Bool
    let name: String
    let first: String
    let second: String
    let firstIcon: String
    let secondIcon: String
    @GestureState private var drag: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    @ViewBuilder private var lens: some View {
        if reduceTransparency {
            Capsule().fill(Color(nsColor: .controlBackgroundColor))
        } else if #available(macOS 26, *) {
            Capsule().fill(.clear).glassEffect(.clear.tint(.cyan.opacity(0.12)), in: .capsule)
        } else {
            Capsule().fill(.ultraThinMaterial)
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width / 2
            let resting: CGFloat = value ? 1 : 0
            let progress = drag ?? resting
            let motion: Animation? = reduceMotion || drag != nil ? nil : .smooth(duration: 0.23)
            ZStack(alignment: .leading) {
                Capsule().fill(.primary.opacity(0.065))
                    .overlay(Capsule().strokeBorder(.primary.opacity(0.055)))
                lens
                    .overlay(Capsule().fill(LinearGradient(
                        colors: [.white.opacity(0.34), .clear, .cyan.opacity(0.09)],
                        startPoint: .top, endPoint: .bottom)))
                    .overlay(Capsule().strokeBorder(LinearGradient(
                        colors: [.white.opacity(0.9), .cyan.opacity(0.25), .white.opacity(0.52)],
                        startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .frame(width: width - 6, height: 36)
                    .shadow(color: .black.opacity(0.14), radius: 3, y: 1.5)
                    .offset(x: 3 + width * progress)
                    .animation(motion, value: progress)
                    .allowsHitTesting(false)
                HStack(spacing: 0) {
                    ForEach([false, true], id: \.self) { item in
                        Label(item ? second : first, systemImage: item ? secondIcon : firstIcon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle((progress > 0.5) == item
                                ? (colorScheme == .dark ? Color.cyan : Color(red: 0, green: 0.27, blue: 0.62))
                                : Color.primary.opacity(0.75))
                            .animation(motion, value: progress > 0.5)
                            .frame(width: width, height: 42)
                    }
                }
            }
            .contentShape(Capsule())
            .gesture(DragGesture(minimumDistance: 0)
                .updating($drag) { gesture, state, transaction in
                    // Don't move on press. Keep the original grab point during a drag.
                    guard state != nil || abs(gesture.translation.width) >= 4 else { return }
                    transaction.disablesAnimations = true
                    state = min(1, max(0, resting + gesture.translation.width / width))
                }
                .onEnded { gesture in
                    let dx = gesture.translation.width
                    if abs(dx) < 4 || (gesture.startLocation.x >= width) != value {
                        value = gesture.location.x >= width
                    } else {
                        value = resting + dx / width >= 0.5
                    }
                })
        }.frame(height:42)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(name)
            .accessibilityValue(value ? second : first)
            .accessibilityAdjustableAction { value = $0 == .increment }
            .focusable()
            .onKeyPress(.leftArrow) { value = false; return .handled }
            .onKeyPress(.rightArrow) { value = true; return .handled }
    }
}
