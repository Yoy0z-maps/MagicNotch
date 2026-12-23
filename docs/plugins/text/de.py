# Text der Plug-in-Anleitungen (Deutsch)
UI = dict(
    install_line="Installieren über das Symbol in der Menüleiste → **Plug-in-Store …** → **{name}** → **Erweiterung installieren**.",
    h_shots="Bildschirmfotos", h_how="So geht’s", h_keys="Tastenkürzel", th_key="Kürzel", th_action="Aktion",
    h_settings="Einstellungen", settings_intro="Unter **Einstellungen → {name}**. Unten stehen die Standardwerte.",
    th_setting="Einstellung", th_default="Standard", on="Ein", off="Aus",
    h_perms="Berechtigungen", h_notes="Gut zu wissen",
    others="Weitere Plug-ins", all_plugins="Alle Plug-ins", back="Magic Notch README",
    th_plugin="Plug-in", th_what="Was es macht",
    save_folder="Speicherordner", desktop="Schreibtisch", clap_toggle="Klatscherkennung ein- oder ausschalten",
)

INDEX = dict(
    title="Plug-ins für Magic Notch",
    intro="Plug-ins erweitern Magic Notch um Funktionen. Installiere nur die, die du brauchst, aus dem Plug-in-Store – ohne die App zu aktualisieren. Jede Anleitung erklärt mit Bildschirmfotos, Tastenkürzeln und Einstellungen, was das Plug-in macht.",
    h_install="Ein Plug-in installieren",
    install=[
        "Klicke in der Menüleiste auf den Zauberstab und wähle **Plug-in-Store …**.",
        "Wähle ein Plug-in oder suche nach Namen oder nach dem, was du tun möchtest (zum Beispiel „zip“ oder „Bildschirmfoto“). Jedes Plug-in hat eine Beschreibung und Bildschirmfotos.",
        "Klicke auf **Erweiterung installieren**. Das Plug-in ist sofort aktiv. Braucht es Bedienungshilfen oder Bildschirmaufnahme, öffnet sich direkt nach der Installation ein Fenster mit den Berechtigungen: Klicke auf **Erlauben …**, dann fragt macOS nach oder öffnet die passende Stelle in den Systemeinstellungen. Nach anderen Berechtigungen wie Mikrofon oder Kamera fragt macOS, wenn du die Funktion zum ersten Mal nutzt.",
    ],
    manage="Um ein Plug-in auszuschalten, seine Einstellungen zu öffnen oder es zu entfernen, nutze den Plug-in-Store oder **Einstellungen → Plug-ins**. Die Einstellungen jedes Plug-ins erscheinen unter seinem Namen in der Seitenleiste der Einstellungen.",
    h_updates="Updates",
    updates="Magic Notch sucht einmal am Tag nach Plug-in-Updates und lädt sie im Hintergrund (abschaltbar unter Einstellungen → Plug-ins). Ein geladenes Update wird beim nächsten Öffnen von Magic Notch übernommen. Installiert werden nur Plug-ins, die der Entwickler von Magic Notch signiert hat, und erst nach einer Prüfung.",
    h_trouble="Wenn etwas nicht klappt",
    trouble=[
        "Halte beim Öffnen von Magic Notch ⌥ (Wahltaste) gedrückt, um ohne Plug-ins zu starten. Schalte das Plug-in dann unter Einstellungen → Plug-ins aus oder entferne es.",
        "Beendet sich Magic Notch beim Laden eines Plug-ins, wird dieses Plug-in beim nächsten Öffnen automatisch ausgeschaltet, und die Notch zeigt dir, welches es war.",
        "Update von 0.x? Wenn du die eingebauten Magie-Funktionen genutzt hast, wird das Magie-Plug-in samt deinen Einstellungen automatisch installiert.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Fenster per Ziehen oder Tastenkürzel auf Hälften, Viertel oder Drittel setzen.",
        steps=[
            "Erlaube Magic Notch auf Nachfrage **Bedienungshilfen** (oder klicke unter Einstellungen → Fensteranordnung auf **Berechtigung anfordern**). Das ist nötig, um Fenster anderer Apps zu bewegen.",
            "Ziehe ein Fenster an der Titelleiste an einen Rand oder in eine Ecke des Bildschirms. Eine Vorschau zeigt die Position; lass los, damit es einrastet.",
            "Oder drücke `⌃⌥` mit einer Pfeil- oder Buchstabentaste (siehe Tabelle). Dieselben Anordnungen findest du im Menüleistensymbol → Fenster einrasten.",
        ],
        keys_note="Die Buchstaben folgen der Bildschirmform: `U` `I` oben und `J` `K` unten für Viertel; `D` `F` `G` für Drittel von links nach rechts; `E` `R` `T` für zwei Drittel.",
        perms="**Bedienungshilfen**, um Fenster anderer Apps zu bewegen und ihre Größe zu ändern.",
        notes=[
            "Zielbereiche: linker oder rechter Rand ergibt eine Hälfte, der obere Rand maximiert, eine Ecke ergibt ein Viertel, der untere Rand ein Drittel.",
            "`⌃⌥⌫` stellt die Größe wieder her, die das Fenster vor dem Einrasten hatte.",
            "Mit mehreren Displays schicken `⌃⌥⌘←` und `⌃⌥⌘→` das Fenster auf das vorherige oder nächste Display.",
            "Melden die Einstellungen, dass ein Kürzel nicht registriert werden konnte, nutzt es schon eine andere App. Ändere es dort oder ziehe die Fenster.",
        ],
    ),
    menubartidy=dict(
        one="Versteckt selten genutzte Menüleistensymbole hinter einem Pfeil.",
        steps=[
            "Nach der Installation erscheint links neben dem Zauberstab in der Menüleiste ein Pfeil. Unter macOS 26 erscheint zusätzlich eine Trennlinie (|).",
            "Halte ⌘ gedrückt und ziehe die Symbole, die du ausblenden willst, links neben den Pfeil. Unter macOS 27 kannst du sie auch in der Liste **Auszublendende Apps** unter **Einstellungen → Menüleiste** einschalten. Unter macOS 26 ziehst du sie links neben die Trennlinie.",
            "Klicke auf den Pfeil, um sie auszublenden, und erneut, um sie einzublenden.",
        ],
        perms="Unter macOS 27 wird **Bedienungshilfen** genutzt, um die Position der Symbole zu lesen und welche Apps Symbole in der Menüleiste haben. Unter macOS 26 nicht nötig.",
        notes=[
            "Unter macOS 27 verschwinden ausgeblendete Symbole ganz aus der Menüleiste. Eine App, die du währenddessen öffnest, bleibt sichtbar, sofern sie nicht unter „Auszublendende Apps“ steht.",
            "Ist die Menüleiste voll, legt macOS überzählige Symbole in seine «-Taste. Landet auch der Pfeil dort, klicke auf « und dann auf den Pfeil oder nutze die Liste „Auszublendende Apps“ in den Einstellungen.",
            "Unter macOS 27 muss Magic Notch im Ordner „Programme“ liegen, um Symbole auszublenden.",
            "Eigene Elemente von macOS wie Uhr oder Kontrollzentrum werden nie ausgeblendet. Elemente, die macOS nur zeitweise zeigt, etwa die Spielmodus-Anzeige, können während des Ausblendens ebenfalls verschwinden.",
            "Unter macOS 26 muss die Trennlinie links vom Pfeil stehen. Ausgeblendet werden nur Symbole links der Trennlinie.",
            "Nach dem Einblenden verschwinden die Symbole nach 10 Sekunden von selbst wieder. Ist der Zeiger auf der Menüleiste, wartet es etwas länger. Zeit ändern oder ausschalten kannst du in den Einstellungen.",
            "Die Notch öffnet sich nicht, während du Menüleistensymbole oder Fenster ziehst – nur beim Ziehen von Dateien oder Text.",
        ],
    ),
    capture=dict(
        one="Bildschirmfotos, Markierungen und Bildschirmaufnahmen im Stil von CleanShot.",
        extra_shots=[("../../screenshots/{code}/capture.jpg", "Der Editor: Pfeile, Nummern, Text, Hervorheben, Weichzeichnen und Schwärzen")],
        steps=[
            "Schalte Magic Notch beim ersten Mal unter **Systemeinstellungen → Datenschutz & Sicherheit → Bildschirm- & Systemaudioaufnahme** ein und öffne Magic Notch erneut.",
            "Drücke `⌥⇧4` und ziehe, um einen Bereich aufzunehmen. `⌥⇧5` nimmt ein Fenster auf, `⌥⇧3` den ganzen Bildschirm.",
            "In der Ecke erscheint eine Schnellvorschau. Kopieren, sichern, bearbeiten oder anheften – oder direkt in eine andere App ziehen. Doppelklick öffnet den Editor.",
            "Drücke `⌥⇧7`, um den Bildschirm aufzunehmen. Zum Beenden klicke auf den roten Timer in der Menüleiste oder drücke erneut `⌥⇧7`.",
        ],
        perms="**Bildschirm- & Systemaudioaufnahme** (erforderlich). **Mikrofon** und **Kamera** nur, wenn du sie zur Aufnahme hinzufügst. **Bedienungshilfen** nur für automatisches Scrollen und das Einblenden von Tastenanschlägen.",
        notes=[
            "Editor: Pfeile, Linien, Rechtecke, Ellipsen, Text, Nummern, Textmarker, Weichzeichnen und Schwärzen. **Hintergrund** fügt Rand, Verlauf, abgerundete Ecken und Schatten hinzu. Umschalt für gerade Linien, mit ⌘ ziehen zum Verschieben, Entf zum Löschen, ⌘Z zum Widerrufen.",
            "Scroll-Aufnahme (`⌥⇧6`): Bereich wählen und im roten Rahmen langsam nach unten scrollen. Mit erlaubten Bedienungshilfen kann automatisch gescrollt werden. Erneut `⌥⇧6` beendet sie.",
            "Angeheftete Aufnahmen schweben über anderen Fenstern. Scrollen zoomt, Doppelklick schließt, und mit „Klicks durchlassen“ arbeitest du darunter weiter.",
            "Nach der Aufnahme kannst du in der Schnellvorschau Anfang und Ende kürzen oder ein GIF erstellen. ⌥-Klick auf den roten Timer verwirft die Aufnahme.",
            "`⌥⇧8` kopiert den Text im gewählten Bereich (OCR). `⌥⇧9` kopiert die Farbe unter dem Zeiger als Hex-Code.",
            "Aufnahmen werden als PNG auf dem Schreibtisch gesichert. Einen anderen Ordner wählst du in den Einstellungen. Ist automatisches Sichern aus, erzeugt nur **Sichern** in der Schnellvorschau eine Datei.",
        ],
    ),
    compress=dict(
        one="Zips, die unter Windows sauber aufgehen, und Windows-Zips ohne Zeichensalat.",
        steps=[
            "Klicke auf das Menüleistensymbol → **Komprimieren** → **Komprimierungsfenster öffnen**.",
            "Lege Dateien oder Ordner auf **Komprimieren**, um ein Windows-taugliches Zip zu erstellen, oder auf **Entpacken**, um ein Archiv zu entpacken. Dateien mit kaputten Namen gehören auf **Zeichensalat korrigieren**.",
            "Du kannst auch eine Datei in der Dateiablage mit rechts anklicken oder ein Archiv im Finder mit rechts anklicken → **Öffnen mit** → **Magic Notch**.",
        ],
        perms="Keine.",
        notes=[
            "Warum Namen kaputtgehen: Viele Windows-Programme speichern Dateinamen in der lokalen Codepage (CP949 für Koreanisch, Shift_JIS für Japanisch, GBK oder Big5 für Chinesisch), ohne es zu vermerken, und macOS liest sie mit einer anderen Kodierung. Das Plug-in erkennt die Kodierung an den Namen selbst und nutzt die Sprachen deines Macs als Hinweis. Liegt es falsch, wähle die Kodierung im Komprimierungsfenster.",
            "Vom Mac zu Windows: Namen werden in UTF-8 mit zusammengesetzten Zeichen (NFC) geschrieben, unter Windows unzulässige Zeichen (`\\ / : * ? \" < > |`) ersetzt und Mac-spezifische Dateien weggelassen. Nutzt der Empfänger ein älteres Windows in einer anderen Sprache, wähle dessen Kodierung in den Einstellungen.",
            "Namen, die das Archivierungsprogramm zu Zeichensalat wie „∫∏∞Ìº≠“ gemacht hat, werden wieder zum Original („보고서“). Enthaltene Dateien und Ordner werden mit korrigiert.",
            "Passwortgeschützte Zips fragen nach dem Passwort. Liegt im Archiv nur ein Objekt auf oberster Ebene, wird es direkt entpackt; sonst landet alles in einem Ordner mit dem Namen des Archivs.",
            "Das Erstellen von 7z, RAR oder passwortgeschützten Zips wird noch nicht unterstützt. Diese Formate lassen sich nur entpacken.",
        ],
    ),
    magic=dict(
        one="Fenster per Klatschen, iPhone oder Handgeste anordnen und Töne für Ereignisse abspielen.",
        steps=[
            "Öffne **Einstellungen → Magie**. Ereignistöne und Fensteranordnung bleiben aus, bis du sie einschaltest.",
            "Lege unter **Fensteranordnung** fest, welche App auf welchem Display wohin kommt, und probiere es mit **Jetzt testen** aus.",
            "Wähle den Auslöser: zweimal klatschen, dein registriertes iPhone kommt in die Nähe, oder die Hände vor der Kamera zusammenführen und wieder öffnen.",
            "Wähle unter **Töne** einen Ton für Ereignisse wie Ladegerät anschließen, niedrigen Akkustand, Thunderbolt-Gerät anschließen oder Ruhezustand des Bildschirms.",
        ],
        perms="Nur für eingeschaltete Funktionen: **Mikrofon** (Klatschen), **Bluetooth** (iPhone in der Nähe), **Kamera** (Handgeste), **Automation** und **Bedienungshilfen** (Fenster anderer Apps bewegen).",
        notes=[
            "Die Klatscherkennung misst nur die Lautstärke. Nichts wird aufgenommen oder gespeichert. Ändere die Empfindlichkeit, wenn Klatscher fehlen oder andere Geräusche auslösen.",
            "Für die Näheerkennung klicke auf **Nach Geräten in der Nähe suchen** und wähle dein iPhone. Das funktioniert per Bluetooth auch bei schlafendem Display.",
            "Solange die Handgeste eingeschaltet ist, bleibt die Kamera an (grüne Leuchte). Die Handposition wird nur auf diesem Mac ausgewertet.",
            "{chime} ändert eine macOS-Einstellung. Schalte die Option vor dem Entfernen des Plug-ins wieder aus, damit der Ladeton zurückkommt.",
            "Einstellungen aus Magic Notch 0.x und der App MacMagic werden übernommen.",
        ],
    ),
    memo=dict(
        one='Schnelle Notizen über die Notiztaste in der Notch oder mit ⌃⌥N.',
        steps=[
            'Öffne die Notch und klicke in der oberen Leiste links neben der Stecknadel auf die Notiztaste. Du kannst auch überall `⌃⌥N` drücken.',
            'Notiz eingeben und Return drücken. Sie wird oben in der Liste gesichert. Beim Tippen bleibt die Notch offen, auch wenn der Zeiger sie verlässt.',
            'Bewege den Zeiger über eine Notiz, um sie zu kopieren, zu bearbeiten oder zu löschen. Bearbeiten geht auch per Doppelklick oder Kontextmenü.',
        ],
        perms='Keine.',
        notes=[
            'Notizen werden nur auf diesem Mac unter `~/Library/Application Support/MagicNotch/Memo/memos.json` gesichert und nirgendwohin gesendet. Nur dein Benutzerkonto kann die Datei lesen.',
            'Nach dem Löschen einer Notiz erscheint unten einige Sekunden lang **Widerrufen**. **Einstellungen → Notizen → Alle löschen** lässt sich nicht widerrufen.',
            '**Einstellungen → Notizen → Als Textdatei exportieren** sichert alle Notizen mit Datum in einer Textdatei.',
            'Was du gerade getippt hast, bleibt erhalten, wenn sich die Notch schließt. Mit Esc schließt du die Notch.',
            'Erfordert Magic Notch 1.2.0 oder neuer. Aktualisiere über das Menüleistensymbol → **Nach Updates suchen …**.',
        ],
    ),
)
