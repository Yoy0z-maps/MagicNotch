<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <b>Deutsch</b> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# Komprimieren

**Zips, die unter Windows sauber aufgehen, und Windows-Zips ohne Zeichensalat.**

> Installieren per Rechtsklick auf das Symbol in der Menüleiste → **Plug-in-Store …** → **Komprimieren** → **Erweiterung installieren**.

Behebt zips vom Mac, die unter Windows kaputt aussehen, und zips aus Windows, deren Namen auf dem Mac zerbrechen.

- **Windows-kompatible zips:** Namen in UTF-8 und normalisiert (NFC), unter Windows unzulässige Zeichen ersetzt, ohne .DS_Store, __MACOSX und ._-Dateien
- **Sauberes Entpacken:** erkennt und entpackt Windows-zips mit koreanischen, japanischen oder chinesischen Namen korrekt
- **Kaputte Namen reparieren:** macht Namen, die das Archivierungsprogramm als „∫∏∞Ìº≠“ hinterlassen hat, wieder lesbar
- **Viele Formate:** entpackt auch 7z, rar, tar, gz, bz2, xz, iso, cab, lzh und passwortgeschützte zips
- Dateien ins Komprimierungsfenster ziehen, in der Dateiablage rechtsklicken oder im Finder **Öffnen mit → Magic Notch** wählen
- Keine Berechtigungen nötig

## Bildschirmfotos

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="Ablegen zum Komprimieren oder Entpacken"><br>
  <sub>Ablegen zum Komprimieren oder Entpacken</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Zeichensalat aus Windows-zips, behoben"><br>
  <sub>Zeichensalat aus Windows-zips, behoben</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="Kodierung, Mac-Dateien und Speicherort"><br>
  <sub>Kodierung, Mac-Dateien und Speicherort</sub>
</p>

## So geht’s

1. Klicke mit der rechten Maustaste auf das Menüleistensymbol → **Komprimieren** → **Komprimierungsfenster öffnen**.
2. Lege Dateien oder Ordner auf **Komprimieren**, um ein Windows-taugliches Zip zu erstellen, oder auf **Entpacken**, um ein Archiv zu entpacken. Dateien mit kaputten Namen gehören auf **Zeichensalat korrigieren**.
3. Du kannst auch eine Datei in der Dateiablage mit rechts anklicken oder ein Archiv im Finder mit rechts anklicken → **Öffnen mit** → **Magic Notch**.

## Tastenkürzel

| Kürzel | Aktion |
|---|---|
| `—` | Komprimierungsfenster öffnen |

`—` bedeutet, dass es anfangs keinen Kurzbefehl gibt. Lege sie unter **Einstellungen → Tastaturkurzbefehle** fest, ändere oder deaktiviere sie – dort siehst du auch, wenn einer mit einem macOS-Kurzbefehl kollidiert.

## Einstellungen

Unter **Einstellungen → Komprimieren**. Unten stehen die Standardwerte.

| Einstellung | Standard |
|---|---|
| Komprimieren › Dateinamen-Kodierung | UTF-8 (empfohlen) |
| Komprimieren › Mac-spezifische Dateien weglassen (.DS_Store, __MACOSX, ._-Dateien) | Ein |
| Komprimieren › Getrennte Zeichen zusammensetzen (NFC, korrigiert Umlaute) | Ein |
| Komprimieren › Unter Windows unzulässige Zeichen ersetzen (: ? * usw.) | Ein |
| Komprimieren › Bereits komprimierte Dateien (Fotos, Videos) unverändert speichern | Ein |
| Entpacken › Namenskodierung | Automatisch erkennen |
| Entpacken › Mac-spezifische Dateien weglassen (.DS_Store, __MACOSX, ._-Dateien) | Ein |
| Entpacken › Archiv nach dem Entpacken in den Papierkorb legen | Aus |
| Speicherort › Ergebnisse sichern | Neben dem Original |
| Speicherort › Nach Abschluss im Finder zeigen | Ein |

## Berechtigungen

Keine.

## Gut zu wissen

- Warum Namen kaputtgehen: Viele Windows-Programme speichern Dateinamen in der lokalen Codepage (CP949 für Koreanisch, Shift_JIS für Japanisch, GBK oder Big5 für Chinesisch), ohne es zu vermerken, und macOS liest sie mit einer anderen Kodierung. Das Plug-in erkennt die Kodierung an den Namen selbst und nutzt die Sprachen deines Macs als Hinweis. Liegt es falsch, wähle die Kodierung im Komprimierungsfenster.
- Vom Mac zu Windows: Namen werden in UTF-8 mit zusammengesetzten Zeichen (NFC) geschrieben, unter Windows unzulässige Zeichen (`\ / : * ? " < > |`) ersetzt und Mac-spezifische Dateien weggelassen. Nutzt der Empfänger ein älteres Windows in einer anderen Sprache, wähle dessen Kodierung in den Einstellungen.
- Namen, die das Archivierungsprogramm zu Zeichensalat wie „∫∏∞Ìº≠“ gemacht hat, werden wieder zum Original („보고서“). Enthaltene Dateien und Ordner werden mit korrigiert.
- Passwortgeschützte Zips fragen nach dem Passwort. Liegt im Archiv nur ein Objekt auf oberster Ebene, wird es direkt entpackt; sonst landet alles in einem Ordner mit dem Namen des Archivs.
- Das Erstellen von 7z, RAR oder passwortgeschützten Zips wird noch nicht unterstützt. Diese Formate lassen sich nur entpacken.

---

Weitere Plug-ins: [Fensteranordnung](windowsnap.md) · [Menüleiste aufräumen](menubartidy.md) · [Aufnahme](capture.md) · [Notizen](memo.md) · [Wachhalten](keepawake.md) · [Stoppuhr](stopwatch.md) · [Systemmonitor](systemmonitor.md) · [Menüleisten-Buddy](buddy.md) · [Batterie](battery.md) · [Dateien umwandeln](convert.md) · [Tastatur reinigen](keyclean.md) · [Arbeitsbereich](workspace.md) · [iPhone-Nähe](proximity.md) · [Ereignistöne](eventsounds.md)

[Alle Plug-ins](README.md) · [Magic Notch README](../../../docs/i18n/README.de.md)
