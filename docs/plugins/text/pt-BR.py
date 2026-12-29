# Texto dos guias de plugins (Português do Brasil)
UI = dict(
    install_line="Instale clicando com o botão direito no ícone da barra de menus → **Loja de plugins…** → **{name}** → **Instalar extensão**.",
    h_shots="Capturas de tela", h_how="Como usar", h_keys="Atalhos", th_key="Atalho", th_action="Ação",
    h_settings="Ajustes", settings_intro="Abra **Ajustes → {name}**. Os valores padrão estão abaixo.",
    th_setting="Ajuste", th_default="Padrão", on="Ativado", off="Desativado",
    h_perms="Permissões", h_notes="Bom saber",
    others="Outros plugins", all_plugins="Todos os plugins", back="README do Magic Notch",
    th_plugin="Plugin", th_what="O que faz",
    save_folder="Pasta de destino", desktop="Mesa", clap_toggle="Ativar ou desativar a detecção de palmas",
    keys_change='Estes são os atalhos padrão. Altere ou desative-os em **Ajustes → Atalhos de teclado**, que também avisa se algum conflitar com um atalho do macOS.',
    keys_set='`—` significa que não há atalho no início. Defina, altere ou desative-os em **Ajustes → Atalhos de teclado**, que também avisa se algum conflitar com um atalho do macOS.',
)

INDEX = dict(
    title="Plugins do Magic Notch",
    intro="Os plugins adicionam recursos ao Magic Notch. Instale só os que quiser pela Loja de plugins, sem atualizar o app. Cada guia explica o que o plugin faz, com capturas, atalhos e ajustes.",
    h_install="Instalar um plugin",
    install=[
        "Clique com o botão direito na varinha mágica da barra de menus e escolha **Loja de plugins…**. (Um clique normal abre o notch.)",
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
        "Você usava o plugin Mágica? A partir da 1.3 ele foi dividido em [Espaço de trabalho](workspace.md), [Proximidade do iPhone](proximity.md) e [Sons de eventos](eventsounds.md); ao atualizar, os plugins dos recursos que você usava são instalados com seus ajustes.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Encaixe janelas em metades, quartos ou terços arrastando ou com um atalho.",
        steps=[
            "Quando for pedido, permita **Acessibilidade** para o Magic Notch (ou clique em **Solicitar permissão** em Ajustes → Ajuste de janelas). É necessário para mover janelas de outros apps.",
            "Arraste uma janela pela barra de título até uma borda ou um canto da tela. Uma prévia mostra onde ela vai ficar; solte para encaixar.",
            "Ou pressione `⌃⌥` com uma seta ou letra (veja a tabela). As mesmas posições ficam no menu do botão direito do ícone da barra de menus → Encaixe de janelas.",
        ],
        keys_note="As letras seguem o formato da tela: `U` `I` em cima e `J` `K` embaixo para os quartos; `D` `F` `G` para os terços da esquerda para a direita; `E` `R` `T` para os dois terços.",
        perms="**Acessibilidade**, para mover e redimensionar janelas de outros apps.",
        notes=[
            "Zonas de arraste: a borda esquerda ou direita dá uma metade, a borda superior maximiza, um canto dá um quarto e a borda inferior um terço.",
            "`⌃⌥⌫` volta a janela ao tamanho que ela tinha antes de ser encaixada.",
            "Com mais de uma tela, `⌃⌥⌘←` e `⌃⌥⌘→` levam a janela para a tela anterior ou a seguinte.",
            "Se um atalho não fizer nada, outro app pode estar usando a mesma combinação. Escolha outra em **Ajustes → Atalhos de teclado** ou arraste as janelas.",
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
        one="Faça capturas de tela, adicione anotações e grave a tela.",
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
            "Clique com o botão direito no ícone da barra de menus → **Compactar** → **Abrir janela de compactação**.",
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
    workspace=dict(
        one="Abra de uma vez um grupo de apps e coloque cada um na sua tela e lugar, com duas palmas, um gesto com a mão ou o menu.",
        steps=[
            "Em **Ajustes → Espaço de trabalho**, em **Posição dos apps**, escolha os apps que abrem e onde cada um fica (tela e posição: metade esquerda, tela cheia etc.). Para começar, Safari e Notas estão lá como exemplo.",
            "Clique em **Testar agora** para conferir se os apps ficam no lugar. Na primeira vez, permita **Automação** e **Acessibilidade** quando o macOS pedir.",
            "Em **Gatilhos**, escolha como abrir: duas palmas (microfone) ou juntar e afastar as mãos na frente da câmera (câmera). Você também pode clicar com o botão direito na varinha da barra de menus → **Abrir espaço de trabalho agora**.",
            "Para abrir quando o iPhone chegar perto, instale também o plugin [Proximidade do iPhone](proximity.md).",
        ],
        keys_note="Com a detecção de palmas ativada, `⌃⌥⌘M` pausa e retoma a detecção — útil em reuniões ou com música alta.",
        perms="Só pede o que os recursos ativados precisam: **Microfone** (palmas), **Câmera** (gesto com a mão), **Automação** e **Acessibilidade** (abrir apps e mover as janelas).",
        notes=[
            "Encaixar uma janela na borda da tela ou ajustar o tamanho com um atalho é o plugin [Ajuste de janelas](windowsnap.md). Espaço de trabalho abre vários apps de uma vez e os posiciona.",
            "A detecção de palmas só mede o volume. Nada é gravado nem salvo. Se ela perder palmas ou reagir a outros sons, mude a sensibilidade.",
            "Enquanto o gesto com a mão estiver ativado, a câmera fica ligada (luz verde). A posição das mãos é analisada só neste Mac.",
            "A posição dos apps e os ajustes de palmas do antigo plugin Mágica, do Magic Notch 0.x e do app MacMagic são mantidos.",
        ],
    ),
    proximity=dict(
        one="Quando o iPhone registrado chega perto, a tela em repouso acorda e seu espaço de trabalho abre.",
        steps=[
            "Em **Ajustes → Proximidade do iPhone**, em **Buscar dispositivos próximos**, clique em **Iniciar busca**. Na primeira vez, o macOS pede permissão de **Bluetooth**.",
            "Deixe o iPhone ao lado do Mac, escolha-o na lista e clique em **Adicionar**. Se vários dispositivos não tiverem nome, escolha o de sinal mais forte (o número mais próximo de 0).",
            "Em **Quando chegar perto**, escolha a **Distância de detecção** e ative ou desative as ações (**Acordar a tela em repouso**, **Abrir espaço de trabalho**).",
        ],
        perms="Só **Bluetooth**, para ouvir a intensidade do sinal dos dispositivos próximos.",
        notes=[
            "Um iPhone que já está perto quando a detecção começa não conta como chegada. Funciona quando você sai (o sinal fica fraco por cerca de um minuto) e volta.",
            "Depois de executar uma vez, não executa de novo por 10 minutos — um sinal instável não fica acordando a tela nem reabrindo apps.",
            "Se a tela estiver bloqueada, só acorda a tela e abre o espaço de trabalho depois do desbloqueio (em até 3 minutos).",
            "**Abrir espaço de trabalho** precisa do plugin [Espaço de trabalho](workspace.md). Sem ele, só a tela acorda.",
            "O iPhone troca o endereço Bluetooth de vez em quando. Um iPhone com nome próprio é encontrado de novo pelo nome; se continuar aparecendo “Ainda não visto desde que o app abriu”, adicione-o de novo.",
            "Só escuta a intensidade do sinal; não salva nem envia informações do dispositivo ou localização. O iPhone registrado no antigo plugin Mágica é mantido.",
        ],
    ),
    eventsounds=dict(
        one="Toca o som que você escolher para carregador, bateria, dispositivos Thunderbolt/USB, repouso e mais.",
        steps=[
            "Fica ativado assim que é instalado. Em **Ajustes → Sons de eventos**, ative ou desative cada evento.",
            "Clique em **Escolher…** para usar seu próprio arquivo de som e em ▶ para ouvi-lo. **Padrão** volta ao som original.",
            "Para ouvir só os seus sons em vez do som de carregamento do macOS, ative {chime}.",
        ],
        perms="Não precisa de permissões.",
        notes=[
            "{chime} só vale enquanto este plugin está ativado. Desative-o, remova-o ou encerre o Magic Notch e o som de carregamento volta.",
            "Eventos de energia, dispositivos e repouso só acordam o plugin quando o macOS avisa, então deixá-lo ativado quase não gasta bateria.",
            "Os sons e os ajustes de ativação do antigo plugin Mágica e do Magic Notch 0.x são mantidos.",
        ],
    ),
    memo=dict(
        one="Anote ou dite notas rápidas pelo botão de notas do notch ou com ⌃⌥N.",
        steps=[
            "Abra o notch e clique no botão de notas à esquerda do alfinete, na barra superior. Também dá para pressionar `⌃⌥N` de qualquer lugar. Mude a ordem dos botões da barra superior em **Ajustes → Aparência → Botões da barra superior**.",
            "Digite uma nota e pressione Return. Ela é salva no topo da lista. Enquanto você digita, o notch não fecha mesmo se o ponteiro sair.",
            "Para falar em vez de digitar, clique no microfone do campo de texto e fale; depois clique no microfone de novo ou pressione Return.",
            "Passe o ponteiro sobre uma nota para copiar, editar ou apagar. Também dá para editar com clique duplo ou pelo menu de contexto.",
        ],
        perms="As permissões de **Microfone** e **Reconhecimento de fala** são pedidas só no primeiro ditado. Para digitar não é preciso permissão.",
        notes=[
            "As notas ficam salvas só neste Mac, em `~/Library/Application Support/MagicNotch/Memo/memos.json`, e nunca são enviadas para outro lugar. Só a sua conta de usuário pode ler o arquivo.",
            "O ditado usa o reconhecimento de fala da Apple neste Mac; o áudio nunca é salvo nem enviado. O modelo de voz de cada idioma é baixado uma única vez, na primeira vez. Dá para ditar até 2 minutos seguidos. Escolha o idioma em **Ajustes → Notas → Idioma do ditado**.",
            "Ao apagar uma nota, **Desfazer** aparece embaixo por alguns segundos. **Ajustes → Notas → Apagar tudo** não pode ser desfeito.",
            "**Ajustes → Notas → Exportar como arquivo de texto** salva todas as notas com a data em um arquivo de texto.",
            "O que você estava digitando continua lá quando o notch fecha. Pressione Esc para fechar o notch.",
            "Requer o Magic Notch 1.3.0 ou posterior. Atualize clicando com o botão direito no ícone da barra de menus → **Buscar Atualizações…**.",
        ],
    ),
    keepawake=dict(
        one="Mantém o Mac acordado até você desligar, por um tempo definido ou enquanto apps escolhidos estiverem abertos.",
        steps=[
            "Abra o notch e clique no botão da xícara na barra superior. Também dá para ativar pelo menu ao clicar com o botão direito na varinha mágica da barra de menus.",
            "O botão grande liga pelo tempo padrão ou desliga. Clique em ∞, 15 min, 30 min, 1 h, 2 h ou 5 h abaixo para ligar por esse tempo.",
            "Enquanto está ligado, o tempo restante aparece ao lado do notch recolhido. Quando o tempo acaba ou você desliga, o Mac volta a entrar em repouso normalmente.",
        ],
        perms="Nenhuma.",
        notes=[
            "**Condições de apps**: escolha apps nos Ajustes e o Mac fica acordado sozinho enquanto eles estiverem abertos (ou só quando estiverem em primeiro plano). Ao sair do app, o Mac entra em repouso normalmente. Por exemplo, o Keynote numa apresentação.",
            "Na bateria, desliga quando o nível cai abaixo do valor escolhido (10% por padrão) e o notch avisa. As condições de apps também podem valer só na tomada.",
            "Com **Permitir que a tela desligue**, a tela apaga normalmente e só o Mac fica acordado — bom para downloads ou música.",
            "Fechar a tampa ou escolher Repouso no menu Apple ainda coloca o Mac em repouso.",
        ],
    ),
    stopwatch=dict(
        one="Cronômetro, Pomodoro e timer no notch.",
        steps=[
            "Abra o notch e clique no botão do cronômetro na barra superior.",
            "Escolha Cronômetro, Pomodoro ou Timer e clique em ▶. Continua contando mesmo com o notch recolhido.",
            "Quando uma fase Pomodoro ou o timer termina, o notch avisa com um som. Clique no tempo ao lado do notch recolhido para abrir esta tela de novo.",
        ],
        perms="Nenhuma.",
        notes=[
            "O Pomodoro alterna 25 minutos de foco com pausas curtas de 5 minutos e faz uma pausa longa de 15 minutos após 4 rodadas. Mude os tempos, as rodadas e se a próxima fase começa sozinha nos Ajustes.",
            "No cronômetro, **Volta** registra tempos parciais.",
            "A duração do timer é escolhida na tela do notch (10 minutos por padrão).",
        ],
    ),
    systemmonitor=dict(
        one="Veja no notch o uso de CPU, GPU, memória, rede e disco, e os apps que mais usam CPU.",
        steps=[
            "Abra o notch e clique no botão do medidor na barra superior.",
            "CPU, GPU, memória e rede aparecem com um gráfico do último minuto. Abaixo ficam o espaço livre em disco, a velocidade de leitura e gravação, o swap e a pressão de memória.",
            "À direita aparecem os cinco apps que mais usam CPU agora.",
        ],
        perms="Nenhuma.",
        notes=[
            "Só mede enquanto esta tela está aberta no notch, então não gasta recursos no resto do tempo.",
            "Escolha CPU, memória ou velocidade de download em **Mostrar ao lado do notch recolhido** para medir a cada 2 segundos e mostrar sempre ao lado do notch recolhido.",
            "Processos de outros usuários e alguns do sistema podem não aparecer na lista.",
            "Nada é salvo nem enviado.",
        ],
    ),
    buddy=dict(
        one="Um personagem fofo ou uma varinha cintilante na barra de menus que acelera conforme a CPU trabalha.",
        steps=[
            "Clique com o botão direito na varinha da barra de menus e escolha um personagem em **Companheiro da barra de menus**. Se mantiver a varinha, os efeitos aparecem nela.",
            "Quanto mais a CPU trabalha, mais rápido o personagem se move, com efeitos maiores acima de 20%, 45% e 75%.",
            "Para ver a varinha e um personagem juntos, escolha **Ao lado da varinha** em **Mostrar**, nos ajustes.",
        ],
        perms="Nenhuma.",
        notes=[
            "A CPU é medida a cada 2 segundos, e tudo para enquanto a tela está em repouso.",
            "Com Reduzir Movimento ativado nos Ajustes do Sistema, ele fica parado e só o nível dos efeitos muda.",
            "Ao desativar ou remover o plugin, a varinha original volta.",
        ],
    ),
    battery=dict(
        one="Veja a bateria em detalhes e receba um aviso quando ela chegar à carga que você quer.",
        steps=[
            "Abra o notch e clique no botão da bateria na barra superior. Você vê o tempo restante, a potência do carregador e do sistema, a temperatura, os ciclos e a capacidade máxima.",
            "Quando a bateria chega à meta de carga (80% por padrão), o notch avisa com um som — boa hora para tirar da tomada.",
            "Também avisa quando a bateria fica abaixo de um nível escolhido (20% por padrão) ou passa de uma temperatura (40 °C por padrão).",
        ],
        perms="Nenhuma.",
        notes=[
            "Este plug-in nunca interrompe nem altera o carregamento. A partir do macOS 26.4, dá para definir um limite de carga de 80 a 100% em **Ajustes do Sistema → Bateria → ⓘ ao lado de Carregamento**, e o plug-in lê e mostra esse limite. **Alterar limite…** abre esse ajuste.",
            "Enquanto o carregamento está pausado no limite, aparece algo como “Carregamento pausado em 85%”.",
            "Por padrão, **Mostrar ao lado do notch recolhido** mostra o nível da bateria só ao carregar. Dá para mostrar sempre ou desativar.",
            "As informações da bateria só são lidas neste Mac; nada é salvo nem enviado.",
        ],
    ),
    convert=dict(
        one="Converte fotos e vídeos do Mac como HEIC, WebP e MOV em JPG, PNG, MP4 ou GIF que abrem em qualquer lugar.",
        steps=[
            "Clique com o botão direito numa foto ou vídeo na bandeja de arquivos e escolha **Converter para JPG** ou outra opção.",
            "Ou clique com o botão direito na varinha mágica da barra de menus → **Converter arquivos…** para abrir a janela e solte os arquivos nela. Escolha no topo da janela em que as fotos e os vídeos serão convertidos.",
            "O original fica intacto e um novo arquivo com o mesmo nome é criado. Se o nome já existir, um número é adicionado.",
        ],
        perms="Nenhuma.",
        notes=[
            "Fotos: converte HEIC, WebP, AVIF, JPEG XL, RAW e mais em JPG ou PNG. A rotação é aplicada à imagem e dados como a data da foto são mantidos. A localização (GPS) é removida por padrão. Áreas transparentes ficam brancas no JPG.",
            "Vídeos: converte MOV HEVC e ProRes do iPhone em MP4 H.264/AAC, que roda no Windows, no Android e na web. GIFs usam os primeiros 30 segundos.",
            "Os novos arquivos vão para a mesma pasta do original e entram na bandeja de arquivos ao terminar. Mude **Salvar em** nos Ajustes.",
            "Tudo acontece neste Mac; nenhum arquivo é enviado.",
        ],
    ),
    keyclean=dict(
        one="Bloqueia todas as teclas enquanto você limpa o teclado, para que nada aconteça, aperte o que apertar.",
        steps=[
            "Primeiro permita o acesso de **Acessibilidade** ao Magic Notch, pela janela que aparece logo após instalar ou em **Permitir…** em Ajustes → Limpar teclado.",
            "Abra o notch, clique no botão do teclado na barra superior e depois em **Iniciar limpeza**. Também dá para começar pelo menu ao clicar com o botão direito na varinha mágica.",
            "Quando a tela escurecer, limpe o teclado. Ao terminar, segure com o trackpad o botão **Segure para encerrar** na tela.",
        ],
        perms="**Acessibilidade**: necessária para bloquear as teclas.",
        notes=[
            "O teclado não consegue encerrar, então a limpeza não para por engano. O tempo para segurar o botão (1,5 segundo por padrão) muda nos Ajustes.",
            "Defina **Encerrar automaticamente** entre 30 segundos e 5 minutos para terminar sozinho. Mesmo em **Até você encerrar**, termina após 15 minutos.",
            "Se o app parar de responder, o macOS libera o bloqueio e o teclado volta a funcionar.",
            "O botão liga/desliga e o Touch ID não podem ser bloqueados. O trackpad continua funcionando.",
        ],
    ),
)

# 1.3에서 나뉜 매직 플러그인의 안내 (docs/plugins/<언어>/magic.md)
MAGIC = dict(
    note="Desde o Magic Notch 1.3, este plugin foi dividido em três plugins.",
    th_old="Antiga Mágica", th_new="A partir da 1.3",
    auto="Ao atualizar para a 1.3, os plugins dos recursos que você usava são instalados com seus ajustes e o plugin Mágica é removido. Se ele estava desativado, só é removido — instale o que precisar pela Loja de plugins. O Magic Notch 1.0–1.2 pode continuar usando o plugin Mágica.",
)
