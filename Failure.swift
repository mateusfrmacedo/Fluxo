import SwiftUI

struct DownloadFailure: Identifiable {
    let id = UUID()
    let options: Options
    private let completed: Int
    private let status: Int32?
    private let titleKey: String
    private let guidanceKey: String
    var title: String { tr(titleKey) }

    init(_ raw: String, options: Options, completed: Int = 0, status: Int32? = nil) {
        let text = raw.lowercased()
        let rules: [([String],String,String)] = [
            (["no space left","disk full","errno 28"],"Espaço insuficiente","Libere espaço no Mac ou escolha outra pasta de destino."),
            (["permission denied","operation not permitted","read-only file system"],"Sem acesso à pasta","Escolha uma pasta em que você possa salvar arquivos."),
            (["private video","video is private","private account"],"Conteúdo privado","O site restringiu o acesso. Confira se o vídeo está disponível publicamente."),
            (["drm protected","drm-protected","protected by drm","has drm"],"Conteúdo protegido","O Fluxo não baixa conteúdo com proteção DRM."),
            (["unsupported url","no suitable extractor"],"Link não compatível","Tente o link direto da página do vídeo ou outro site compatível."),
            (["requested format","no video formats","no suitable formats","only images"],"Formato indisponível","Feche o aviso e escolha outra resolução ou formato. Se possível, use a melhor resolução disponível."),
            (["http error 429","too many requests","rate-limit","rate limit"],"Limite de solicitações","O site limitou as consultas. Aguarde alguns minutos antes de tentar novamente."),
            (["sign in","log in","login required","requires authentication","only available to registered","http error 401"],"O site exige login","O Fluxo não usa a sessão do navegador. Confira se o link abre sem entrar em uma conta."),
            (["geo restricted","not available in your country","not available in your region"],"Restrição regional","O site não disponibiliza este conteúdo na sua região."),
            (["http error 403","forbidden"],"Acesso recusado","O site recusou a solicitação. Confira se o link ainda é válido e se o vídeo é público."),
            (["http error 404","http error 410","video unavailable","video is unavailable","has been removed","no longer available"],"Conteúdo indisponível","Confira o link. O conteúdo pode ter sido removido ou estar temporariamente indisponível."),
            (["timed out","timeout","network is unreachable","connection refused","connection reset","failed to resolve","name resolution","nodename nor servname","getaddrinfo","unable to connect"],"Falha de conexão","Confira sua conexão e tente novamente. O site também pode estar fora do ar."),
            (["postprocessing","ffmpeg","conversion failed"],"Falha na conversão","Confira o espaço disponível ou escolha outro formato de saída."),
            (["launch-failed"],"Falha ao iniciar o download","Reabra o Fluxo. Se o problema continuar, reinstale o aplicativo.")
        ]
        let rule = rules.first { entry in entry.0.contains { text.contains($0) } }
        self.options = options
        self.completed = completed
        self.status = status
        titleKey = rule?.1 ?? "Não foi possível baixar"
        guidanceKey = rule?.2 ?? "Confira se o vídeo abre no navegador. Tente novamente ou escolha outro formato."
    }

    var guidance: String {
        let partial = completed > 0 ? tr("Itens concluídos") + ": \(completed). " + tr("A nova tentativa usa a mesma seleção.") + " " : ""
        return partial + tr(guidanceKey)
    }

    var diagnostic: String {
        let version = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "dev"
        let resolution = options.audio ? tr("Áudio") : options.height == 0 ? tr("Automática") : "\(options.height)p"
        let code = status.map(String.init) ?? "—"
        return """
        Fluxo \(version) · \(title)
        \(tr("Formato")): \(options.audio ? options.audioFormat : options.videoFormat)
        \(tr("Resolução")): \(resolution)
        \(tr("Playlist")): \(options.playlist ? tr("sim") : tr("não"))
        \(tr("Itens concluídos")): \(completed)
        \(tr("Código de saída")): \(code)
        """
    }
}

struct FailureAlert: View {
    let failure: DownloadFailure
    let retry: () -> Void
    let close: () -> Void
    @State private var copied = false

    @ViewBuilder private var surface: some View {
        let shape = RoundedRectangle(cornerRadius:28,style:.continuous)
        if #available(macOS 26, *) {
            shape.fill(.clear).glassEffect(.regular,in:shape)
        } else {
            shape.fill(.regularMaterial).overlay(shape.strokeBorder(.white.opacity(0.32)))
        }
    }

    private var retryButton: some View {
        Button(action:retry) {
            Label(tr("Tentar novamente"),systemImage:"arrow.clockwise")
                .font(.headline).frame(maxWidth:.infinity,minHeight:29)
        }.keyboardShortcut(.defaultAction)
    }

    var body: some View {
        VStack(spacing:14) {
            Image(systemName:"exclamationmark.triangle.fill")
                .font(.system(size:40)).symbolRenderingMode(.multicolor)
                .accessibilityLabel(tr("Aviso"))
            Text(failure.title).font(.title2.bold())
            Text(failure.guidance).foregroundStyle(.secondary)
                .fixedSize(horizontal:false,vertical:true)
            if #available(macOS 26, *) {
                retryButton.buttonStyle(.glassProminent).tint(.blue)
            } else {
                retryButton.buttonStyle(.borderedProminent)
            }
            HStack {
                Button(copied ? tr("Copiado") : tr("Copiar detalhes")) {
                    NSPasteboard.general.clearContents()
                    copied = NSPasteboard.general.setString(failure.diagnostic,forType:.string)
                }.help(failure.diagnostic)
                Spacer()
                Button(tr("Fechar"),action:close).keyboardShortcut(.cancelAction)
            }
        }.multilineTextAlignment(.center).padding(24).frame(width:370)
            .background(surface).shadow(color:.black.opacity(0.18),radius:20,y:8)
    }
}
