# Texto dos guias de plugins (Português do Brasil)
UI = dict(
    install_line="Instale pelo ícone da barra de menus → **Loja de plugins…** → **{name}** → **Instalar extensão**.",
    h_shots="Capturas de tela", h_how="Como usar", h_keys="Atalhos", th_key="Atalho", th_action="Ação",
    h_settings="Ajustes", settings_intro="Abra **Ajustes → {name}**. Os valores padrão estão abaixo.",
    th_setting="Ajuste", th_default="Padrão", on="Ativado", off="Desativado",
    h_perms="Permissões", h_notes="Bom saber",
    others="Outros plugins", all_plugins="Todos os plugins", back="README do Magic Notch",
    th_plugin="Plugin", th_what="O que faz",
    save_folder="Pasta de destino", desktop="Mesa", clap_toggle="Ativar ou desativar a detecção de palmas",
)

INDEX = dict(
    title="Plugins do Magic Notch",
    intro="Os plugins adicionam recursos ao Magic Notch. Instale só os que quiser pela Loja de plugins, sem atualizar o app. Cada guia explica o que o plugin faz, com capturas, atalhos e ajustes.",
    h_install="Instalar um plugin",
    install=[
        "Clique na varinha mágica da barra de menus e escolha **Loja de plugins…**.",
        "Escolha um plugin ou busque pelo nome ou pelo que você quer fazer (por exemplo, “zip” ou “captura”). Cada plugin tem uma descrição e capturas.",
        "Clique em **Instalar extensão**. O plugin é ativado na hora. Se ele precisar de Acessibilidade ou Gravação de tela, uma janela de permissões abre logo após a instalação: clique em **Permitir…** e o macOS pergunta ou abre a seção certa dos Ajustes do Sistema. As outras permissões, como microfone ou câmera, o macOS pede na primeira vez que você usar o recurso.",
    ],
    manage="Para desativar um plugin, abrir os ajustes dele ou removê-lo, use a Loja de plugins ou **Ajustes → Plugins**. Os ajustes de cada plugin aparecem na barra lateral de Ajustes com o nome dele.",
    h_updates="Atualizações",
    updates="O Magic Notch procura atualizações de plugins uma vez por dia e as baixa em segundo plano (dá para desativar em Ajustes → Plugins). Uma atualização baixada é aplicada na próxima vez que você abrir o Magic Notch. Só são instalados plugins assinados pelo desenvolvedor do Magic Notch, depois de verificados.",
    h_trouble="Se algo der errado",
    trouble=[
        "Mantenha ⌥ (Option) pressionada ao abrir o Magic Notch para iniciar sem plugins. Depois desative ou remova o plugin em Ajustes → Plugins.",
        "Se o Magic Notch fechar ao carregar um plugin, esse plugin é desativado automaticamente na próxima abertura e o notch avisa qual foi.",
        "Veio da 0.x? Se você usava os recursos de Mágica embutidos, o plugin Mágica é instalado automaticamente, com os seus ajustes.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Encaixe janelas em metades, quartos ou terços arrastando ou com um atalho.",
        steps=[
            "Quando for pedido, permita **Acessibilidade** para o Magic Notch (ou clique em **Solicitar permissão** em Ajustes → Ajuste de janelas). É necessário para mover janelas de outros apps.",
            "Arraste uma janela pela barra de título até uma borda ou um canto da tela. Uma prévia mostra onde ela vai ficar; solte para encaixar.",
            "Ou pressione `⌃⌥` com uma seta ou letra (veja a tabela). As mesmas posições ficam no ícone da barra de menus → Encaixe de janelas.",
        ],
        keys_note="As letras seguem o formato da tela: `U` `I` em cima e `J` `K` embaixo para os quartos; `D` `F` `G` para os terços da esquerda para a direita; `E` `R` `T` para os dois terços.",
        perms="**Acessibilidade**, para mover e redimensionar janelas de outros apps.",
        notes=[
            "Zonas de arraste: a borda esquerda ou direita dá uma metade, a borda superior maximiza, um canto dá um quarto e a borda inferior um terço.",
            "`⌃⌥⌫` volta a janela ao tamanho que ela tinha antes de ser encaixada.",
            "Com mais de uma tela, `⌃⌥⌘←` e `⌃⌥⌘→` levam a janela para a tela anterior ou a seguinte.",
            "Se os Ajustes avisarem que um atalho não pôde ser registrado, outro app já está usando esse atalho. Mude-o nesse app ou arraste as janelas.",
        ],
    ),
    menubartidy=dict(
        one="Esconda atrás de uma seta os ícones da barra de menus que você pouco usa.",
        steps=[
            "Depois de instalar, aparece uma seta à esquerda da varinha mágica na barra de menus. No macOS 26 também aparece um divisor (|).",
            "Mantenha ⌘ pressionado e arraste os ícones que deseja ocultar para a esquerda da seta. No macOS 27 você também pode ativá-los na lista **Apps para ocultar** em **Ajustes → Barra de menus**. No macOS 26, arraste-os para a esquerda do divisor.",
            "Clique na seta para ocultá-los. Clique de novo para mostrá-los.",
        ],
        perms="No macOS 27, a permissão de **Acessibilidade** é usada para ler a posição dos ícones e quais apps têm ícones na barra de menus. Não é necessária no macOS 26.",
        notes=[
            "No macOS 27, os ícones ocultos saem totalmente da barra de menus. Um app aberto enquanto estão ocultos continua visível, a menos que esteja em Apps para ocultar.",
            "Quando a barra de menus fica cheia, o macOS coloca os ícones que não cabem no botão «. Se a seta também for parar lá, clique em « e depois na seta, ou use a lista Apps para ocultar dos Ajustes.",
            "No macOS 27, o Magic Notch precisa estar na pasta Aplicativos para ocultar ícones.",
            "Itens do próprio macOS, como o relógio e a Central de Controle, nunca são ocultados. Itens que o macOS mostra por um tempo, como o indicador do Modo de Jogo, podem sumir também enquanto os ícones estão ocultos.",
            "No macOS 26, mantenha o divisor à esquerda da seta. Só são ocultados os ícones à esquerda do divisor.",
            "Depois de mostrados, os ícones se ocultam sozinhos após 10 segundos. Se o ponteiro estiver na barra de menus, espera um pouco mais. Mude o tempo ou desative nos Ajustes.",
            "O notch não abre enquanto você arrasta ícones da barra de menus ou janelas. Ele só abre ao arrastar arquivos ou texto.",
        ],
    ),
    capture=dict(
        one="Capturas de tela, anotações e gravação de tela no estilo do CleanShot.",
        extra_shots=[("../../screenshots/{code}/capture.jpg", "O editor: setas, números, texto, marca-texto, desfoque e tarja")],
        steps=[
            "Na primeira vez, ative o Magic Notch em **Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela e Áudio do Sistema** e abra o Magic Notch de novo.",
            "Pressione `⌥⇧4` e arraste para capturar uma área. `⌥⇧5` captura uma janela e `⌥⇧3` a tela inteira.",
            "Uma prévia rápida aparece no canto. Copie, salve, edite ou fixe, ou arraste direto para outro app. Clique duas vezes para editar.",
            "Pressione `⌥⇧7` para gravar a tela. Para parar, clique no timer vermelho da barra de menus ou pressione `⌥⇧7` de novo.",
        ],
        perms="**Gravação de Tela e Áudio do Sistema** (obrigatória). **Microfone** e **Câmera** só se você os incluir nas gravações. **Acessibilidade** só para a rolagem automática e para mostrar as teclas.",
        notes=[
            "Editor: setas, linhas, retângulos, elipses, texto, números, marca-texto, desfoque e tarja. **Fundo** adiciona margem, degradê, cantos arredondados e sombra. Shift para linhas retas, arrastar com ⌘ para mover, Delete para apagar, ⌘Z para desfazer.",
            "Captura com rolagem (`⌥⇧6`): escolha uma área e role devagar para baixo dentro da moldura vermelha. Com Acessibilidade permitida, a rolagem pode ser automática. Pressione `⌥⇧6` de novo para terminar.",
            "Capturas fixadas ficam acima das outras janelas. Role para dar zoom, clique duas vezes para fechar e ative o clique através para trabalhar por baixo.",
            "Depois de gravar, corte o início e o fim ou exporte um GIF pela prévia rápida. Clique com ⌥ no timer vermelho para descartar a gravação.",
            "`⌥⇧8` copia o texto da área escolhida (OCR). `⌥⇧9` copia a cor sob o ponteiro como código hexadecimal.",
            "As capturas são salvas em PNG na Mesa. Escolha outra pasta nos Ajustes. Com o salvamento automático desativado, só **Salvar** na prévia rápida cria um arquivo.",
        ],
    ),
    compress=dict(
        one="Zips que abrem direitinho no Windows, e zips do Windows sem nomes embaralhados.",
        steps=[
            "Clique no ícone da barra de menus → **Compactar** → **Abrir janela de compactação**.",
            "Solte arquivos ou pastas em **Compactar** para criar um zip compatível com Windows, ou em **Extrair** para descompactar. Solte os arquivos com nomes quebrados em **Corrigir nomes ilegíveis**.",
            "Você também pode clicar com o botão direito num arquivo da bandeja de arquivos, ou clicar com o botão direito num arquivo compactado no Finder → **Abrir com** → **Magic Notch**.",
        ],
        perms="Nenhuma.",
        notes=[
            "Por que os nomes quebram: muitas ferramentas do Windows gravam os nomes na página de código local (CP949 para coreano, Shift_JIS para japonês, GBK ou Big5 para chinês) sem avisar, e o macOS os lê com outra codificação. O plugin descobre a codificação pelos próprios nomes, usando os idiomas do seu Mac como pista. Se errar, escolha a codificação na janela de compactação.",
            "Do Mac para o Windows: os nomes são gravados em UTF-8 com os caracteres compostos (NFC), os caracteres que o Windows não aceita (`\\ / : * ? \" < > |`) são trocados e os arquivos exclusivos do Mac ficam de fora. Se quem recebe usa um Windows antigo em outro idioma, escolha a codificação dele nos Ajustes.",
            "Nomes que o Utilitário de Arquivo deixou ilegíveis, como “∫∏∞Ìº≠”, voltam ao original (“보고서”). Os arquivos e pastas de dentro também são corrigidos.",
            "Zips com senha pedem a senha. Se o arquivo tiver um só item na raiz, ele é extraído como está; senão, tudo vai para uma pasta com o nome do arquivo.",
            "Ainda não dá para criar 7z, RAR nem zip com senha. Esses formatos só podem ser extraídos.",
        ],
    ),
    magic=dict(
        one="Organize janelas com palmas, com o iPhone ou com um gesto, e toque sons para eventos.",
        steps=[
            "Abra **Ajustes → Mágica**. Os sons de eventos e a organização de janelas ficam desativados até você ativá-los.",
            "Em **Organização de janelas**, defina qual app vai para onde em cada tela e teste com **Testar agora**.",
            "Escolha o gatilho: bater palmas duas vezes, seu iPhone registrado chegar perto, ou juntar e afastar as mãos na frente da câmera.",
            "Em **Sons**, escolha um som para eventos como conectar o carregador, bateria fraca, conectar um dispositivo Thunderbolt ou a tela entrar em repouso.",
        ],
        perms="Pedidas só para os recursos que você ativar: **Microfone** (palmas), **Bluetooth** (proximidade do iPhone), **Câmera** (gesto das mãos), **Automação** e **Acessibilidade** (mover janelas de outros apps).",
        notes=[
            "A detecção de palmas só mede o volume do som. Nada é gravado nem guardado. Ajuste a sensibilidade se ela perder palmas ou reagir a outros ruídos.",
            "Para usar a proximidade, clique em **Buscar dispositivos próximos** e escolha o seu iPhone. Funciona por Bluetooth mesmo com a tela em repouso.",
            "O gesto das mãos mantém a câmera ligada (luz verde) enquanto estiver ativado. A posição das mãos é analisada só neste Mac.",
            "{chime} muda um ajuste do macOS. Para recuperar o som de carregamento, desative essa opção antes de remover o plugin.",
            "Os ajustes do Magic Notch 0.x e do app MacMagic são mantidos.",
        ],
    ),
    memo=dict(
        one='Anote notas rápidas pelo botão de notas do notch ou com ⌃⌥N.',
        steps=[
            'Abra o notch e clique no botão de notas à esquerda do alfinete, na barra superior. Também dá para pressionar `⌃⌥N` de qualquer lugar.',
            'Digite uma nota e pressione Return. Ela é salva no topo da lista. Enquanto você digita, o notch não fecha mesmo se o ponteiro sair.',
            'Passe o ponteiro sobre uma nota para copiar, editar ou apagar. Também dá para editar com clique duplo ou pelo menu de contexto.',
        ],
        perms='Nenhuma.',
        notes=[
            'As notas ficam salvas só neste Mac, em `~/Library/Application Support/MagicNotch/Memo/memos.json`, e nunca são enviadas para outro lugar. Só a sua conta de usuário pode ler o arquivo.',
            'Ao apagar uma nota, **Desfazer** aparece embaixo por alguns segundos. **Ajustes → Notas → Apagar tudo** não pode ser desfeito.',
            '**Ajustes → Notas → Exportar como arquivo de texto** salva todas as notas com a data em um arquivo de texto.',
            'O que você estava digitando continua lá quando o notch fecha. Pressione Esc para fechar o notch.',
            'Requer Magic Notch 1.2.0 ou posterior. Atualize pelo ícone da barra de menus → **Buscar Atualizações…**.',
        ],
    ),
)
