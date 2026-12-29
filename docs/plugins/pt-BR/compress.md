<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <b>Português</b> · <a href="../ru/compress.md">Русский</a></p>

# Compactar

**Zips que abrem direitinho no Windows, e zips do Windows sem nomes embaralhados.**

> Instale clicando com o botão direito no ícone da barra de menus → **Loja de plugins…** → **Compactar** → **Instalar extensão**.

Corrige zips do Mac que aparecem quebrados no Windows e zips do Windows cujos nomes se quebram no Mac.

- **Zips compatíveis com Windows:** nomes em UTF-8 e normalizados (NFC), caracteres inválidos no Windows substituídos, sem .DS_Store, __MACOSX e arquivos ._
- **Extração limpa:** detecta e extrai corretamente zips do Windows com nomes em coreano, japonês ou chinês
- **Conserta nomes quebrados:** devolve ao original os nomes que o Utilitário de Compactação deixou como "∫∏∞Ìº≠"
- **Vários formatos:** também extrai 7z, rar, tar, gz, bz2, xz, iso, cab, lzh e zips com senha
- Solte arquivos na janela de compactação, clique com o botão direito na bandeja ou escolha **Abrir com → Magic Notch** no Finder
- Não precisa de permissões

## Capturas de tela

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="Solte arquivos para compactar ou extrair"><br>
  <sub>Solte arquivos para compactar ou extrair</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Nomes ilegíveis de zips do Windows, corrigidos"><br>
  <sub>Nomes ilegíveis de zips do Windows, corrigidos</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="Codificação, arquivos do Mac e local"><br>
  <sub>Codificação, arquivos do Mac e local</sub>
</p>

## Como usar

1. Clique com o botão direito no ícone da barra de menus → **Compactar** → **Abrir janela de compactação**.
2. Solte arquivos ou pastas em **Compactar** para criar um zip compatível com Windows, ou em **Extrair** para descompactar. Solte os arquivos com nomes quebrados em **Corrigir nomes ilegíveis**.
3. Você também pode clicar com o botão direito num arquivo da bandeja de arquivos, ou clicar com o botão direito num arquivo compactado no Finder → **Abrir com** → **Magic Notch**.

## Atalhos

| Atalho | Ação |
|---|---|
| `—` | Abrir janela de compactação |

`—` significa que não há atalho no início. Defina, altere ou desative-os em **Ajustes → Atalhos de teclado**, que também avisa se algum conflitar com um atalho do macOS.

## Ajustes

Abra **Ajustes → Compactar**. Os valores padrão estão abaixo.

| Ajuste | Padrão |
|---|---|
| Compactar › Codificação de nomes de arquivo | UTF-8 (recomendado) |
| Compactar › Omitir arquivos exclusivos do Mac (.DS_Store, __MACOSX, arquivos ._) | Ativado |
| Compactar › Unir letras separadas (NFC, corrige acentos) | Ativado |
| Compactar › Substituir caracteres inválidos no Windows (: ? * etc.) | Ativado |
| Compactar › Guardar como estão os arquivos já compactados (fotos, vídeos) | Ativado |
| Extrair › Codificação de nomes | Detectar automaticamente |
| Extrair › Omitir arquivos exclusivos do Mac (.DS_Store, __MACOSX, arquivos ._) | Ativado |
| Extrair › Mover o arquivo compactado para o Lixo após extrair | Desativado |
| Local › Salvar resultados | Ao lado do original |
| Local › Mostrar no Finder ao terminar | Ativado |

## Permissões

Nenhuma.

## Bom saber

- Por que os nomes quebram: muitas ferramentas do Windows gravam os nomes na página de código local (CP949 para coreano, Shift_JIS para japonês, GBK ou Big5 para chinês) sem avisar, e o macOS os lê com outra codificação. O plugin descobre a codificação pelos próprios nomes, usando os idiomas do seu Mac como pista. Se errar, escolha a codificação na janela de compactação.
- Do Mac para o Windows: os nomes são gravados em UTF-8 com os caracteres compostos (NFC), os caracteres que o Windows não aceita (`\ / : * ? " < > |`) são trocados e os arquivos exclusivos do Mac ficam de fora. Se quem recebe usa um Windows antigo em outro idioma, escolha a codificação dele nos Ajustes.
- Nomes que o Utilitário de Arquivo deixou ilegíveis, como “∫∏∞Ìº≠”, voltam ao original (“보고서”). Os arquivos e pastas de dentro também são corrigidos.
- Zips com senha pedem a senha. Se o arquivo tiver um só item na raiz, ele é extraído como está; senão, tudo vai para uma pasta com o nome do arquivo.
- Ainda não dá para criar 7z, RAR nem zip com senha. Esses formatos só podem ser extraídos.

---

Outros plugins: [Ajuste de janelas](windowsnap.md) · [Organizar barra de menus](menubartidy.md) · [Captura](capture.md) · [Notas](memo.md) · [Sem repouso](keepawake.md) · [Cronômetro](stopwatch.md) · [Monitor do sistema](systemmonitor.md) · [Companheiro da barra de menus](buddy.md) · [Bateria](battery.md) · [Converter arquivos](convert.md) · [Limpar teclado](keyclean.md) · [Espaço de trabalho](workspace.md) · [Proximidade do iPhone](proximity.md) · [Sons de eventos](eventsounds.md)

[Todos os plugins](README.md) · [README do Magic Notch](../../../docs/i18n/README.pt-BR.md)
