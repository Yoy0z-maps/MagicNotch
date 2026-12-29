<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <b>Deutsch</b> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone-Nähe

**Kommt dein registriertes iPhone in die Nähe, wacht der Bildschirm auf und dein Arbeitsbereich öffnet sich.**

> Installieren per Rechtsklick auf das Symbol in der Menüleiste → **Plug-in-Store …** → **iPhone-Nähe** → **Erweiterung installieren**.

Dein Mac merkt, wenn du zurück bist.

- **iPhone registrieren:** in den Einstellungen Geräte in der Nähe suchen und deins wählen
- **Bildschirm wecken:** kommt dein registriertes iPhone in die Nähe, wacht der Bildschirm auf
- **Arbeitsbereich öffnen:** mit dem Plug-in Arbeitsbereich öffnen sich deine Apps – bei gesperrtem Bildschirm nach dem Entsperren
- **Abstand:** auf dem Schreibtisch, im gleichen Raum oder an der Tür
- Reagiert nicht auf ein iPhone, das beim Start schon da ist, und pausiert nach jedem Durchlauf 10 Minuten
- Hört nur die Bluetooth-Signalstärke; Geräteinfos oder Standorte werden weder gespeichert noch gesendet
- Fragt nach der Bluetooth-Berechtigung

## Bildschirmfotos

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="Mit dem iPhone zurück – der Bildschirm wacht auf"><br>
  <sub>Mit dem iPhone zurück – der Bildschirm wacht auf</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="iPhone registrieren und Abstand wählen"><br>
  <sub>iPhone registrieren und Abstand wählen</sub>
</p>

## So geht’s

1. Klicke unter **Einstellungen → iPhone-Nähe** bei **Nach Geräten in der Nähe suchen** auf **Suche starten**. Beim ersten Mal fragt macOS nach der **Bluetooth**-Berechtigung.
2. Lege das iPhone neben den Mac, wähle es in der Liste und klicke auf **Hinzufügen**. Haben mehrere Geräte keinen Namen, nimm das mit dem stärksten Signal (die Zahl, die 0 am nächsten ist).
3. Wähle unter **Wenn es in die Nähe kommt** den **Erkennungsabstand** und schalte die Aktionen ein oder aus (**Schlafenden Bildschirm wecken**, **Arbeitsbereich öffnen**).

## Einstellungen

Unter **Einstellungen → iPhone-Nähe**. Unten stehen die Standardwerte.

| Einstellung | Standard |
|---|---|
| Wenn es in die Nähe kommt › Erkennungsabstand | Gleicher Raum |
| Wenn es in die Nähe kommt › Schlafenden Bildschirm wecken | Ein |
| Wenn es in die Nähe kommt › Arbeitsbereich öffnen | Ein |

## Berechtigungen

Nur **Bluetooth**, um die Signalstärke von Geräten in der Nähe zu hören.

## Gut zu wissen

- Ein iPhone, das beim Start der Erkennung schon in der Nähe ist, gilt nicht als angekommen. Es wirkt, wenn du weggehst (das Signal etwa eine Minute schwach bleibt) und zurückkommst.
- Nach einem Durchlauf passiert 10 Minuten lang nichts erneut – ein schwankendes Signal weckt den Bildschirm also nicht ständig und öffnet keine Apps neu.
- Ist der Bildschirm gesperrt, wird nur der Bildschirm geweckt; der Arbeitsbereich öffnet sich nach dem Entsperren (innerhalb von 3 Minuten).
- **Arbeitsbereich öffnen** braucht das Plug-in [Arbeitsbereich](workspace.md). Ohne es wird nur der Bildschirm geweckt.
- iPhones wechseln ab und zu ihre Bluetooth-Adresse. Ein iPhone mit eigenem Namen wird über den Namen wiedergefunden; steht weiter „Seit dem Start noch nicht gesehen“ da, füge es erneut hinzu.
- Es hört nur die Signalstärke; Geräteinfos oder Standorte werden weder gespeichert noch gesendet. Ein im alten Plug-in Magie registriertes iPhone bleibt erhalten.

---

Weitere Plug-ins: [Fensteranordnung](windowsnap.md) · [Menüleiste aufräumen](menubartidy.md) · [Aufnahme](capture.md) · [Komprimieren](compress.md) · [Notizen](memo.md) · [Wachhalten](keepawake.md) · [Stoppuhr](stopwatch.md) · [Systemmonitor](systemmonitor.md) · [Menüleisten-Buddy](buddy.md) · [Batterie](battery.md) · [Dateien umwandeln](convert.md) · [Tastatur reinigen](keyclean.md) · [Arbeitsbereich](workspace.md) · [Ereignistöne](eventsounds.md)

[Alle Plug-ins](README.md) · [Magic Notch README](../../../docs/i18n/README.de.md)
