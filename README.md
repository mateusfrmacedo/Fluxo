<img src="Fluxo-icon.png" width="128" alt="Ícone do Fluxo">

# Fluxo

Baixe vídeos e playlists ou salve apenas o áudio. Aplicativo nativo em SwiftUI para **macOS 14 ou posterior em Macs com chip Apple**.

[Baixar o DMG](https://github.com/mateusfrmacedo/Fluxo/releases/latest/download/Fluxo.dmg) · [Versões e checksums](https://github.com/mateusfrmacedo/Fluxo/releases)

<img src="Fluxo.png" width="510" alt="Janela do Fluxo com opções de formato, resolução, playlist e pasta">

## Instalar

<img src="Installer.png" width="640" alt="Arraste o Fluxo para a pasta Aplicativos">

Abra o DMG e arraste Fluxo para Aplicativos. O pacote inclui as ferramentas de download e conversão. A assinatura é local (ad hoc), sem notarização da Apple. O macOS pode bloquear a primeira abertura. Se confiar na origem e tiver conferido o SHA-256, procure a opção **Abrir Mesmo Assim** em Ajustes do Sistema → Privacidade e Segurança após tentar abrir o app.

## Usar

1. Cole um link HTTP ou HTTPS de um site [compatível com yt-dlp](https://github.com/yt-dlp/yt-dlp/blob/master/supportedsites.md).
   O Fluxo consulta o site automaticamente e mostra miniatura, título, duração e tamanho estimado quando disponíveis. Em playlists, a prévia corresponde ao primeiro item. Use **Pular** para continuar sem esperar a consulta.
2. Clique ou arraste o seletor entre **Vídeo** e **Áudio**. O mesmo gesto alterna entre **Novo download** e **Histórico**. O menu de resolução mostra as alturas disponíveis e suas estimativas. Os tamanhos são aproximados, pois dependem das faixas de origem e da conversão. Escolha vídeo (MP4, MOV, MKV, WebM, AVI) ou só áudio (MP3, M4A, WAV, FLAC, Opus). A resolução máxima limita a altura quando informada pelo site. A opção padrão escolhe a melhor disponível.
3. Ao colar um link do YouTube com o parâmetro `list`, o Fluxo seleciona **Playlist inteira** automaticamente. Se preferir, escolha **Só um vídeo**. O Fluxo cria uma subpasta e numera os itens. Com **Só um vídeo**, um link exclusivo de playlist baixa só o primeiro item.
4. Selecione a pasta e clique em **Baixar**. O botão mostra o progresso da transferência atual e pode reiniciar a cada faixa ou item. O efeito Liquid Glass nativo funciona no macOS 26 ou posterior. Versões anteriores usam transparência.
5. Abra **Histórico** para localizar downloads no Finder. O app guarda localmente a data e o caminho do último download de cada arquivo desde a versão 1.1. Remover entradas ou limpar a lista preserva os arquivos.

Use apenas conteúdo que você tem autorização para baixar. O suporte varia conforme o site, a região e a disponibilidade do conteúdo. O app não importa sessões do navegador nem remove DRM. Conversões podem demorar e o cancelamento pode deixar arquivos parciais. O Fluxo evita sobrescrever arquivos existentes. Escolha outra pasta para baixar o mesmo vídeo no mesmo formato em outra resolução.

## Configurações

Clique na engrenagem ou pressione **⌘,** para abrir Configurações. O Fluxo usa o idioma do Mac por padrão e oferece Português, English e Español. A escolha manual fica salva no Mac e muda a interface do app sem reiniciar. Os menus nativos do macOS seguem o sistema.

Escolha a pasta e os formatos padrão. Desative a prévia automática para consultar o site apenas ao solicitar a prévia ou baixar. Você também pode desativar novos registros no histórico.

**Verificar atualizações** consulta a última versão pública no GitHub. Se houver uma versão nova, clique em **Instalar atualização…**. O Fluxo verifica o SHA-256 e abre o DMG. Feche o app e substitua a versão anterior em Aplicativos.

## Quando um download falha

O aviso explica a causa provável. **Tentar novamente** repete a solicitação com as mesmas opções. Em uma playlist, isso inclui a seleção inteira. Os arquivos existentes mantêm a proteção contra sobrescrita. Use **Fechar** para ajustar o formato, a resolução ou a pasta. **Copiar detalhes** coloca um resumo técnico na área de transferência, sem incluir o link, os nomes dos arquivos ou os caminhos locais.

## Compilar e testar

No Mac Apple Silicon com Python 3, Xcode e GitHub CLI autenticado, execute `./build.sh`. O script verifica os hashes das dependências, compila o app e gera `build/Fluxo.dmg`. Para testar, execute `./test.sh` com Python 3 e FFmpeg no PATH. Execute `./test-failure.sh` para testar as mensagens de erro e `./test-preview.sh` para validar a leitura de metadados e o cálculo das estimativas. Use `./test-update.sh --download` para testar a consulta ao GitHub e a verificação do DMG publicado. O teste de download gera um vídeo sintético, serve o arquivo em localhost e verifica as faixas dos dez formatos com o ffprobe incluído.

## Componentes

- [yt-dlp 2026.12.12](https://github.com/yt-dlp/yt-dlp/releases/tag/2026.12.12), indicado na coleção [Skill-Utiliti](https://github.com/mateusfrmacedo/Skill-Utiliti). O executável empacotado inclui componentes sob GPLv3+. [Código-fonte e processo de compilação](https://github.com/yt-dlp/yt-dlp/tree/2026.12.12).
- [Deno 2.9.5](https://github.com/denoland/deno/tree/v2.9.5) para JavaScript.
- [FFmpeg e ffprobe 9.0.1-ntr2](https://github.com/Nothing-Software/FFmpeg-Builds/releases/tag/9.0.1-ntr2), com bibliotecas dinâmicas LGPL. A release de origem contém os arquivos-fonte correspondentes. Licenças, configuração e créditos estão em `Fluxo.app/Contents/Resources/Notices`.
