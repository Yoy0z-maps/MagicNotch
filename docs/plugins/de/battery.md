<p align="center"><a href="../en/battery.md">English</a> · <a href="../ko/battery.md">한국어</a> · <a href="../ja/battery.md">日本語</a> · <a href="../zh-Hans/battery.md">简体中文</a> · <a href="../zh-Hant/battery.md">繁體中文</a> · <a href="../es/battery.md">Español</a> · <a href="../fr/battery.md">Français</a> · <b>Deutsch</b> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# Batterie

**Zeigt den Akku im Detail und meldet sich, wenn er die gewünschte Ladung erreicht.**

> Installieren per Rechtsklick auf das Symbol in der Menüleiste → **Plug-in-Store …** → **Batterie** → **Erweiterung installieren**.

Sieh dir den Akku im Detail an und lass dich benachrichtigen, wenn er die gewünschte Ladung erreicht.

- **Alle Details:** Restzeit, Netzteil- und Systemleistung, Temperatur, Ladezyklen und maximale Kapazität
- **Direkt in der Notch einstellen:** Schwellen für Ladeziel- und Akku-niedrig-Hinweise direkt in der Notch ändern
- **Lade-Hinweise:** Die Notch meldet sich mit einem Ton, wenn der Akku dein Ziel erreicht (standardmäßig 80 %). Sie warnt auch bei niedrigem oder heißem Akku
- **macOS-Ladegrenze:** Zeigt die in macOS festgelegte Ladegrenze und öffnet die Einstellung zum Ändern
- **Neben der eingeklappten Notch:** Zeige den Akkustand beim Laden oder dauerhaft
- Dieses Plug-in stoppt oder ändert das Laden nie selbst. Die Ladegrenze legst du in den macOS-Einstellungen fest
- Keine Berechtigungen nötig
- Erfordert Magic Notch 1.3.0 oder neuer

## Bildschirmfotos

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="Akkudetails und Hinweise in der Notch"><br>
  <sub>Akkudetails und Hinweise in der Notch</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="Lade-Hinweise und macOS-Ladegrenze"><br>
  <sub>Lade-Hinweise und macOS-Ladegrenze</sub>
</p>

## So geht’s

1. Öffne die Notch und klicke in der oberen Leiste auf die Batterie-Taste. Du siehst Restzeit, Netzteil- und Systemleistung, Temperatur, Ladezyklen und maximale Kapazität.
2. Erreicht der Akku dein Ladeziel (standardmäßig 80 %), meldet sich die Notch mit einem Ton – ein guter Moment zum Abstecken.
3. Sie warnt auch, wenn der Akku unter einen gewählten Wert fällt (standardmäßig 20 %) oder wärmer als eine gewählte Temperatur wird (standardmäßig 40 °C).

## Tastenkürzel

| Kürzel | Aktion |
|---|---|
| `—` | Akkustatus öffnen |

`—` bedeutet, dass es anfangs keinen Kurzbefehl gibt. Lege sie unter **Einstellungen → Tastaturkurzbefehle** fest, ändere oder deaktiviere sie – dort siehst du auch, wenn einer mit einem macOS-Kurzbefehl kollidiert.

## Einstellungen

Unter **Einstellungen → Batterie**. Unten stehen die Standardwerte.

| Einstellung | Standard |
|---|---|
| Hinweis bei Ladeziel | 80% |
| Hinweis bei niedrigem Akkustand | 20% |
| Temperaturhinweis | 40 °C |
| Hinweiston | Ein |
| Neben der eingeklappten Notch zeigen | Beim Laden |

## Berechtigungen

Keine.

## Gut zu wissen

- Dieses Plug-in stoppt oder ändert das Laden nie selbst. Ab macOS 26.4 kannst du unter **Systemeinstellungen → Batterie → ⓘ neben Laden** ein Ladelimit von 80–100 % festlegen; das Plug-in liest dieses Limit und zeigt es an. **Limit ändern …** öffnet diese Einstellung.
- Solange das Laden am Limit pausiert, steht dort etwa „Laden bei 85 % pausiert“.
- Standardmäßig zeigt **Neben der eingeklappten Notch zeigen** den Akkustand nur beim Laden. Du kannst ihn dauerhaft zeigen oder ausblenden.
- Akkudaten werden auf diesem Mac nur gelesen, nicht gespeichert oder gesendet.

---

Weitere Plug-ins: [Fensteranordnung](windowsnap.md) · [Menüleiste aufräumen](menubartidy.md) · [Aufnahme](capture.md) · [Komprimieren](compress.md) · [Notizen](memo.md) · [Wachhalten](keepawake.md) · [Stoppuhr](stopwatch.md) · [Systemmonitor](systemmonitor.md) · [Menüleisten-Buddy](buddy.md) · [Dateien umwandeln](convert.md) · [Tastatur reinigen](keyclean.md) · [Arbeitsbereich](workspace.md) · [iPhone-Nähe](proximity.md) · [Ereignistöne](eventsounds.md)

[Alle Plug-ins](README.md) · [Magic Notch README](../../../docs/i18n/README.de.md)
