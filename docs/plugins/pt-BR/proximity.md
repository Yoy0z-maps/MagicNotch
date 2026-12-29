<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <b>Português</b> · <a href="../ru/proximity.md">Русский</a></p>

# Proximidade do iPhone

**Quando o iPhone registrado chega perto, a tela em repouso acorda e seu espaço de trabalho abre.**

> Instale clicando com o botão direito no ícone da barra de menus → **Loja de plugins…** → **Proximidade do iPhone** → **Instalar extensão**.

Seu Mac percebe quando você volta.

- **Registre seu iPhone:** procure dispositivos próximos nos Ajustes e escolha o seu
- **Acorde a tela:** quando o iPhone registrado chega perto, a tela em repouso acorda
- **Abra seu espaço de trabalho:** com o plugin Espaço de trabalho seus apps abrem — depois do desbloqueio, se a tela estiver bloqueada
- **Distância:** na mesa, no mesmo cômodo ou perto da porta
- Ignora um iPhone que já está perto quando começa e descansa 10 minutos depois de executar
- Só escuta a intensidade do sinal Bluetooth; não salva nem envia informações ou localização
- Pede permissão de Bluetooth

## Capturas de tela

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="Volte com o iPhone e a tela acende"><br>
  <sub>Volte com o iPhone e a tela acende</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="Registre o iPhone e escolha a distância"><br>
  <sub>Registre o iPhone e escolha a distância</sub>
</p>

## Como usar

1. Em **Ajustes → Proximidade do iPhone**, em **Buscar dispositivos próximos**, clique em **Iniciar busca**. Na primeira vez, o macOS pede permissão de **Bluetooth**.
2. Deixe o iPhone ao lado do Mac, escolha-o na lista e clique em **Adicionar**. Se vários dispositivos não tiverem nome, escolha o de sinal mais forte (o número mais próximo de 0).
3. Em **Quando chegar perto**, escolha a **Distância de detecção** e ative ou desative as ações (**Acordar a tela em repouso**, **Abrir espaço de trabalho**).

## Ajustes

Abra **Ajustes → Proximidade do iPhone**. Os valores padrão estão abaixo.

| Ajuste | Padrão |
|---|---|
| Quando chegar perto › Distância de detecção | Mesmo cômodo |
| Quando chegar perto › Acordar a tela em repouso | Ativado |
| Quando chegar perto › Abrir espaço de trabalho | Ativado |

## Permissões

Só **Bluetooth**, para ouvir a intensidade do sinal dos dispositivos próximos.

## Bom saber

- Um iPhone que já está perto quando a detecção começa não conta como chegada. Funciona quando você sai (o sinal fica fraco por cerca de um minuto) e volta.
- Depois de executar uma vez, não executa de novo por 10 minutos — um sinal instável não fica acordando a tela nem reabrindo apps.
- Se a tela estiver bloqueada, só acorda a tela e abre o espaço de trabalho depois do desbloqueio (em até 3 minutos).
- **Abrir espaço de trabalho** precisa do plugin [Espaço de trabalho](workspace.md). Sem ele, só a tela acorda.
- O iPhone troca o endereço Bluetooth de vez em quando. Um iPhone com nome próprio é encontrado de novo pelo nome; se continuar aparecendo “Ainda não visto desde que o app abriu”, adicione-o de novo.
- Só escuta a intensidade do sinal; não salva nem envia informações do dispositivo ou localização. O iPhone registrado no antigo plugin Mágica é mantido.

---

Outros plugins: [Ajuste de janelas](windowsnap.md) · [Organizar barra de menus](menubartidy.md) · [Captura](capture.md) · [Compactar](compress.md) · [Notas](memo.md) · [Sem repouso](keepawake.md) · [Cronômetro](stopwatch.md) · [Monitor do sistema](systemmonitor.md) · [Companheiro da barra de menus](buddy.md) · [Bateria](battery.md) · [Converter arquivos](convert.md) · [Limpar teclado](keyclean.md) · [Espaço de trabalho](workspace.md) · [Sons de eventos](eventsounds.md)

[Todos os plugins](README.md) · [README do Magic Notch](../../../docs/i18n/README.pt-BR.md)
