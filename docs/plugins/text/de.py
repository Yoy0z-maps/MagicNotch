# Text der Plug-in-Anleitungen (Deutsch)
UI = dict(
    install_line="Installieren per Rechtsklick auf das Symbol in der Menüleiste → **Plug-in-Store …** → **{name}** → **Erweiterung installieren**.",
    h_shots="Bildschirmfotos", h_how="So geht’s", h_keys="Tastenkürzel", th_key="Kürzel", th_action="Aktion",
    h_settings="Einstellungen", settings_intro="Unter **Einstellungen → {name}**. Unten stehen die Standardwerte.",
    th_setting="Einstellung", th_default="Standard", on="Ein", off="Aus",
    h_perms="Berechtigungen", h_notes="Gut zu wissen",
    others="Weitere Plug-ins", all_plugins="Alle Plug-ins", back="Magic Notch README",
    th_plugin="Plug-in", th_what="Was es macht",
    save_folder="Speicherordner", desktop="Schreibtisch", clap_toggle="Klatscherkennung ein- oder ausschalten",
    keys_change='Das sind die Standardkurzbefehle. Ändere oder deaktiviere sie unter **Einstellungen → Tastaturkurzbefehle** – dort siehst du auch, wenn einer mit einem macOS-Kurzbefehl kollidiert.',
    keys_set='`—` bedeutet, dass es anfangs keinen Kurzbefehl gibt. Lege sie unter **Einstellungen → Tastaturkurzbefehle** fest, ändere oder deaktiviere sie – dort siehst du auch, wenn einer mit einem macOS-Kurzbefehl kollidiert.',
)

INDEX = dict(
    title="Plug-ins für Magic Notch",
    intro="Plug-ins erweitern Magic Notch um Funktionen. Installiere nur die, die du brauchst, aus dem Plug-in-Store – ohne die App zu aktualisieren. Jede Anleitung erklärt mit Bildschirmfotos, Tastenkürzeln und Einstellungen, was das Plug-in macht.",
    h_install="Ein Plug-in installieren",
    install=[
        "Klicke in der Menüleiste mit der rechten Maustaste auf den Zauberstab und wähle **Plug-in-Store …**. (Ein normaler Klick öffnet die Notch.)",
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
        "Hast du das Plug-in Magie benutzt? Ab 1.3 ist es in [Arbeitsbereich](workspace.md), [iPhone-Nähe](proximity.md) und [Ereignistöne](eventsounds.md) aufgeteilt; beim Update werden die Plug-ins der Funktionen, die du benutzt hast, mit deinen Einstellungen installiert.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Fenster per Ziehen oder Tastenkürzel auf Hälften, Viertel oder Drittel setzen.",
        steps=[
            "Erlaube Magic Notch auf Nachfrage **Bedienungshilfen** (oder klicke unter Einstellungen → Fensteranordnung auf **Berechtigung anfordern**). Das ist nötig, um Fenster anderer Apps zu bewegen.",
            "Ziehe ein Fenster an der Titelleiste an einen Rand oder in eine Ecke des Bildschirms. Eine Vorschau zeigt die Position; lass los, damit es einrastet.",
            "Oder drücke `⌃⌥` mit einer Pfeil- oder Buchstabentaste (siehe Tabelle). Dieselben Anordnungen findest du per Rechtsklick auf das Menüleistensymbol → Fenster einrasten.",
        ],
        keys_note="Die Buchstaben folgen der Bildschirmform: `U` `I` oben und `J` `K` unten für Viertel; `D` `F` `G` für Drittel von links nach rechts; `E` `R` `T` für zwei Drittel.",
        perms="**Bedienungshilfen**, um Fenster anderer Apps zu bewegen und ihre Größe zu ändern.",
        notes=[
            "Zielbereiche: linker oder rechter Rand ergibt eine Hälfte, der obere Rand maximiert, eine Ecke ergibt ein Viertel, der untere Rand ein Drittel.",
            "`⌃⌥⌫` stellt die Größe wieder her, die das Fenster vor dem Einrasten hatte.",
            "Mit mehreren Displays schicken `⌃⌥⌘←` und `⌃⌥⌘→` das Fenster auf das vorherige oder nächste Display.",
            "Reagiert ein Kurzbefehl nicht, nutzt vielleicht eine andere App dieselbe Kombination. Wähle unter **Einstellungen → Tastaturkurzbefehle** eine andere oder ziehe die Fenster.",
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
        one="Bildschirmfotos aufnehmen, markieren und den Bildschirm aufzeichnen.",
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
            "Klicke mit der rechten Maustaste auf das Menüleistensymbol → **Komprimieren** → **Komprimierungsfenster öffnen**.",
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
    workspace=dict(
        one="Öffne eine Gruppe von Apps auf einmal und lege jede auf ihren Bildschirm und Platz – mit zweimal Klatschen, einer Handgeste oder dem Menü.",
        steps=[
            "Lege unter **Einstellungen → Arbeitsbereich** bei **App-Platzierung** fest, welche Apps sich öffnen und wohin jede kommt (Bildschirm und Position: linke Hälfte, Vollbild usw.). Zum Start sind Safari und Notizen als Beispiel eingetragen.",
            "Klicke auf **Jetzt testen**, um zu prüfen, ob die Apps an ihrem Platz landen. Erlaube beim ersten Mal **Automation** und **Bedienungshilfen**, wenn macOS fragt.",
            "Wähle unter **Auslöser**, wie er sich öffnet: zweimal klatschen (Mikrofon) oder die Hände vor der Kamera zusammenführen und auseinanderziehen (Kamera). Du kannst auch mit der rechten Maustaste auf den Zauberstab in der Menüleiste klicken → **Arbeitsbereich jetzt öffnen**.",
            "Damit er sich öffnet, wenn dein iPhone in die Nähe kommt, installiere zusätzlich das Plug-in [iPhone-Nähe](proximity.md).",
        ],
        keys_note="Solange die Klatscherkennung aktiv ist, pausiert und startet `⌃⌥⌘M` sie wieder – praktisch in Meetings oder bei lauter Musik.",
        perms="Es fragt nur nach dem, was die eingeschalteten Funktionen brauchen: **Mikrofon** (Klatschen), **Kamera** (Handgeste), **Automation** und **Bedienungshilfen** (Apps öffnen und ihre Fenster verschieben).",
        notes=[
            "Ein einzelnes Fenster an einen Bildschirmrand legen oder per Kurzbefehl anpassen – das macht das Plug-in [Fensteranordnung](windowsnap.md). Arbeitsbereich öffnet mehrere Apps auf einmal und platziert sie.",
            "Die Klatscherkennung misst nur die Lautstärke. Es wird nichts aufgenommen oder gespeichert. Verpasst sie Klatscher oder reagiert sie auf andere Geräusche, ändere die Empfindlichkeit.",
            "Solange die Handgeste aktiv ist, bleibt die Kamera an (grünes Licht). Die Handposition wird nur auf diesem Mac ausgewertet.",
            "App-Platzierung und Klatsch-Einstellungen aus dem alten Plug-in Magie, aus Magic Notch 0.x und aus der App MacMagic bleiben erhalten.",
        ],
    ),
    proximity=dict(
        one="Kommt dein registriertes iPhone in die Nähe, wacht der Bildschirm auf und dein Arbeitsbereich öffnet sich.",
        steps=[
            "Klicke unter **Einstellungen → iPhone-Nähe** bei **Nach Geräten in der Nähe suchen** auf **Suche starten**. Beim ersten Mal fragt macOS nach der **Bluetooth**-Berechtigung.",
            "Lege das iPhone neben den Mac, wähle es in der Liste und klicke auf **Hinzufügen**. Haben mehrere Geräte keinen Namen, nimm das mit dem stärksten Signal (die Zahl, die 0 am nächsten ist).",
            "Wähle unter **Wenn es in die Nähe kommt** den **Erkennungsabstand** und schalte die Aktionen ein oder aus (**Schlafenden Bildschirm wecken**, **Arbeitsbereich öffnen**).",
        ],
        perms="Nur **Bluetooth**, um die Signalstärke von Geräten in der Nähe zu hören.",
        notes=[
            "Ein iPhone, das beim Start der Erkennung schon in der Nähe ist, gilt nicht als angekommen. Es wirkt, wenn du weggehst (das Signal etwa eine Minute schwach bleibt) und zurückkommst.",
            "Nach einem Durchlauf passiert 10 Minuten lang nichts erneut – ein schwankendes Signal weckt den Bildschirm also nicht ständig und öffnet keine Apps neu.",
            "Ist der Bildschirm gesperrt, wird nur der Bildschirm geweckt; der Arbeitsbereich öffnet sich nach dem Entsperren (innerhalb von 3 Minuten).",
            "**Arbeitsbereich öffnen** braucht das Plug-in [Arbeitsbereich](workspace.md). Ohne es wird nur der Bildschirm geweckt.",
            "iPhones wechseln ab und zu ihre Bluetooth-Adresse. Ein iPhone mit eigenem Namen wird über den Namen wiedergefunden; steht weiter „Seit dem Start noch nicht gesehen“ da, füge es erneut hinzu.",
            "Es hört nur die Signalstärke; Geräteinfos oder Standorte werden weder gespeichert noch gesendet. Ein im alten Plug-in Magie registriertes iPhone bleibt erhalten.",
        ],
    ),
    eventsounds=dict(
        one="Spielt den Ton deiner Wahl für Ladegerät, Akku, Thunderbolt-/USB-Geräte, Ruhezustand und mehr.",
        steps=[
            "Nach der Installation ist es sofort aktiv. Schalte unter **Einstellungen → Ereignistöne** jedes Ereignis ein oder aus.",
            "Klicke auf **Auswählen …**, um eine eigene Tondatei zu wählen, und auf ▶, um sie zu hören. **Standard** stellt den ursprünglichen Ton wieder her.",
            "Um statt des macOS-Ladetons nur deine Töne zu hören, schalte {chime} ein.",
        ],
        perms="Keine Berechtigungen nötig.",
        notes=[
            "{chime} gilt nur, solange dieses Plug-in aktiv ist. Wenn du es ausschaltest, entfernst oder Magic Notch beendest, ist der Ladeton wieder da.",
            "Strom-, Geräte- und Ruhezustandsereignisse wecken das Plug-in nur, wenn macOS sie meldet – eingeschaltet kostet es also kaum Akku.",
            "Töne und Ein/Aus-Einstellungen aus dem alten Plug-in Magie und aus Magic Notch 0.x bleiben erhalten.",
        ],
    ),
    memo=dict(
        one="Schnelle Notizen tippen oder diktieren – über die Notiztaste in der Notch oder mit ⌃⌥N.",
        steps=[
            "Öffne die Notch und klicke in der oberen Leiste links neben der Stecknadel auf die Notiztaste. Du kannst auch überall `⌃⌥N` drücken. Die Reihenfolge der Tasten in der oberen Leiste änderst du unter **Einstellungen → Erscheinungsbild → Tasten der oberen Leiste**.",
            "Notiz eingeben und Return drücken. Sie wird oben in der Liste gesichert. Beim Tippen bleibt die Notch offen, auch wenn der Zeiger sie verlässt.",
            "Zum Diktieren klickst du auf das Mikrofon im Eingabefeld und sprichst; danach klickst du erneut auf das Mikrofon oder drückst den Zeilenschalter.",
            "Bewege den Zeiger über eine Notiz, um sie zu kopieren, zu bearbeiten oder zu löschen. Bearbeiten geht auch per Doppelklick oder Kontextmenü.",
        ],
        perms="**Mikrofon** und **Spracherkennung** werden erst beim ersten Diktieren angefragt. Zum Tippen sind keine Berechtigungen nötig.",
        notes=[
            "Notizen werden nur auf diesem Mac unter `~/Library/Application Support/MagicNotch/Memo/memos.json` gesichert und nirgendwohin gesendet. Nur dein Benutzerkonto kann die Datei lesen.",
            "Das Diktat nutzt die Spracherkennung von Apple auf diesem Mac; der Ton wird nie gespeichert oder gesendet. Das Sprachmodell jeder Sprache wird beim ersten Mal einmalig geladen. Du kannst bis zu 2 Minuten am Stück diktieren. Die Sprache wählst du unter **Einstellungen → Notizen → Diktatsprache**.",
            "Nach dem Löschen einer Notiz erscheint unten einige Sekunden lang **Widerrufen**. **Einstellungen → Notizen → Alle löschen** lässt sich nicht widerrufen.",
            "**Einstellungen → Notizen → Als Textdatei exportieren** sichert alle Notizen mit Datum in einer Textdatei.",
            "Was du gerade getippt hast, bleibt erhalten, wenn sich die Notch schließt. Mit Esc schließt du die Notch.",
            "Erfordert Magic Notch 1.3.0 oder neuer. Aktualisiere per Rechtsklick auf das Menüleistensymbol → **Nach Updates suchen …**.",
        ],
    ),
    keepawake=dict(
        one="Hält deinen Mac wach – bis zum Ausschalten, für eine gewählte Zeit oder solange bestimmte Apps laufen.",
        steps=[
            "Öffne die Notch und klicke in der oberen Leiste auf die Kaffeetasse. Du kannst es auch im Menü einschalten, das sich per Rechtsklick auf den Zauberstab in der Menüleiste öffnet.",
            "Die große Taste schaltet es für die Standardzeit ein oder aus. Klicke darunter auf ∞, 15 Min., 30 Min., 1 Std., 2 Std. oder 5 Std., um es so lange einzuschalten.",
            "Solange es an ist, steht die Restzeit neben der eingeklappten Notch. Ist die Zeit um oder schaltest du es aus, schläft der Mac wieder wie gewohnt.",
        ],
        perms="Keine.",
        notes=[
            "**App-Auslöser**: Wähle in den Einstellungen Apps aus. Solange sie laufen (oder nur, wenn sie vorne sind), bleibt der Mac von selbst wach. Beendest du die App, schläft er wieder wie gewohnt. Zum Beispiel Keynote beim Präsentieren.",
            "Im Akkubetrieb schaltet es sich ab, wenn der Akku unter den gewählten Wert fällt (standardmäßig 10 %), und die Notch sagt Bescheid. App-Auslöser lassen sich auch auf Netzbetrieb beschränken.",
            "Mit **Bildschirm darf ausgehen** geht der Bildschirm wie gewohnt aus und nur der Mac bleibt wach – praktisch für Downloads oder Musik.",
            "Zuklappen oder „Ruhezustand“ im Apple-Menü versetzt den Mac trotzdem in den Ruhezustand.",
        ],
    ),
    stopwatch=dict(
        one="Stoppuhr, Pomodoro und Timer in der Notch.",
        steps=[
            "Öffne die Notch und klicke in der oberen Leiste auf die Stoppuhr-Taste.",
            "Wähle Stoppuhr, Pomodoro oder Timer und klicke auf ▶. Die Zeit läuft weiter, wenn die Notch einklappt.",
            "Endet eine Pomodoro-Phase oder der Timer, meldet sich die Notch mit einem Ton. Klicke auf die Zeit neben der eingeklappten Notch, um dieses Fenster wieder zu öffnen.",
        ],
        perms="Keine.",
        notes=[
            "Pomodoro wechselt 25 Minuten Fokus mit 5 Minuten kurzer Pause und macht nach 4 Runden 15 Minuten lange Pause. Zeiten, Runden und ob die nächste Phase von selbst startet, änderst du in den Einstellungen.",
            "In der Stoppuhr hält **Runde** Zwischenzeiten fest.",
            "Die Timer-Dauer wählst du im Notch-Fenster (standardmäßig 10 Minuten).",
        ],
    ),
    systemmonitor=dict(
        one="Zeigt in der Notch die Auslastung von CPU, GPU, Speicher, Netzwerk und Festplatte sowie die Apps mit der höchsten CPU-Last.",
        steps=[
            "Öffne die Notch und klicke in der oberen Leiste auf die Anzeige-Taste.",
            "CPU, GPU, Speicher und Netzwerk erscheinen mit einem Verlauf der letzten Minute. Darunter stehen freier Speicherplatz, Lese- und Schreibtempo, Swap und Speicherdruck.",
            "Rechts siehst du die fünf Apps mit der aktuell höchsten CPU-Last.",
        ],
        perms="Keine.",
        notes=[
            "Es misst nur, solange dieses Fenster in der Notch offen ist – sonst verbraucht es keine Ressourcen.",
            "Wähle unter **Neben der eingeklappten Notch zeigen** CPU, Speicher oder Download-Tempo, um alle 2 Sekunden zu messen und den Wert dauerhaft neben der eingeklappten Notch zu zeigen.",
            "Prozesse anderer Benutzer und manche Systemprozesse erscheinen eventuell nicht in der Liste.",
            "Es wird nichts gespeichert oder gesendet.",
        ],
    ),
    buddy=dict(
        one="Eine niedliche Figur oder ein funkelnder Zauberstab in der Menüleiste, der mit der CPU-Last schneller wird.",
        steps=[
            "Klicke mit der rechten Maustaste auf den Zauberstab in der Menüleiste und wähle unter **Menüleisten-Buddy** eine Figur. Behältst du den Zauberstab, bekommt er die Effekte.",
            "Je höher die CPU-Last, desto schneller die Figur – mit stärkeren Effekten ab 20 %, 45 % und 75 %.",
            "Um Zauberstab und Figur zusammen zu sehen, wähle in den Einstellungen unter **Anzeigen** die Option **Neben dem Zauberstab**.",
        ],
        perms="Keine.",
        notes=[
            "Die CPU wird alle 2 Sekunden gemessen; bei ausgeschaltetem Bildschirm ruhen Messung und Animation.",
            "Ist „Bewegung reduzieren“ in den Systemeinstellungen aktiv, bleibt die Figur stehen und nur die Effektstufe ändert sich.",
            "Schaltest du das Plug-in aus oder entfernst es, kehrt der ursprüngliche Zauberstab zurück.",
        ],
    ),
    battery=dict(
        one="Zeigt den Akku im Detail und meldet sich, wenn er die gewünschte Ladung erreicht.",
        steps=[
            "Öffne die Notch und klicke in der oberen Leiste auf die Batterie-Taste. Du siehst Restzeit, Netzteil- und Systemleistung, Temperatur, Ladezyklen und maximale Kapazität.",
            "Erreicht der Akku dein Ladeziel (standardmäßig 80 %), meldet sich die Notch mit einem Ton – ein guter Moment zum Abstecken.",
            "Sie warnt auch, wenn der Akku unter einen gewählten Wert fällt (standardmäßig 20 %) oder wärmer als eine gewählte Temperatur wird (standardmäßig 40 °C).",
        ],
        perms="Keine.",
        notes=[
            "Dieses Plug-in stoppt oder ändert das Laden nie selbst. Ab macOS 26.4 kannst du unter **Systemeinstellungen → Batterie → ⓘ neben Laden** ein Ladelimit von 80–100 % festlegen; das Plug-in liest dieses Limit und zeigt es an. **Limit ändern …** öffnet diese Einstellung.",
            "Solange das Laden am Limit pausiert, steht dort etwa „Laden bei 85 % pausiert“.",
            "Standardmäßig zeigt **Neben der eingeklappten Notch zeigen** den Akkustand nur beim Laden. Du kannst ihn dauerhaft zeigen oder ausblenden.",
            "Akkudaten werden auf diesem Mac nur gelesen, nicht gespeichert oder gesendet.",
        ],
    ),
    convert=dict(
        one="Wandelt Mac-Fotos und -Videos wie HEIC, WebP und MOV in JPG, PNG, MP4 oder GIF um, die sich überall öffnen lassen.",
        steps=[
            "Klicke in der Dateiablage mit der rechten Maustaste auf ein Foto oder Video und wähle **In JPG umwandeln** oder eine andere Option.",
            "Oder öffne per Rechtsklick auf den Zauberstab in der Menüleiste → **Dateien umwandeln …** das Fenster und zieh die Dateien hinein. Oben im Fenster wählst du, wozu Fotos und Videos werden.",
            "Das Original bleibt unverändert, und es entsteht eine neue Datei mit demselben Namen. Ist der Name vergeben, wird eine Zahl angehängt.",
        ],
        perms="Keine.",
        notes=[
            "Fotos: wandelt HEIC, WebP, AVIF, JPEG XL, RAW und mehr in JPG oder PNG um. Die Drehung wird ins Bild übernommen, Angaben wie das Aufnahmedatum bleiben erhalten. Ortsdaten (GPS) werden standardmäßig entfernt. Transparente Bereiche werden in JPG weiß.",
            "Videos: wandelt HEVC- und ProRes-MOV vom iPhone in H.264/AAC-MP4 um, das unter Windows, Android und im Web läuft. GIFs verwenden die ersten 30 Sekunden.",
            "Neue Dateien landen im selben Ordner wie das Original und kommen danach in die Dateiablage. **Speichern in** änderst du in den Einstellungen.",
            "Alles passiert auf diesem Mac; es werden keine Dateien gesendet.",
        ],
    ),
    keyclean=dict(
        one="Blockiert alle Tasten, während du die Tastatur abwischst – egal, was du drückst, es passiert nichts.",
        steps=[
            "Erlaube Magic Notch zuerst die **Bedienungshilfen** – im Fenster, das direkt nach der Installation erscheint, oder über **Erlauben …** unter Einstellungen → Tastatur reinigen.",
            "Öffne die Notch, klicke in der oberen Leiste auf die Tastatur-Taste und dann auf **Reinigung starten**. Starten geht auch im Menü per Rechtsklick auf den Zauberstab.",
            "Wird der Bildschirm dunkel, wisch die Tastatur ab. Danach hältst du die Taste **Gedrückt halten zum Beenden** auf dem Bildschirm mit dem Trackpad gedrückt.",
        ],
        perms="**Bedienungshilfen**: nötig, um Tasten zu blockieren.",
        notes=[
            "Mit der Tastatur lässt es sich nicht beenden – beim Wischen stoppt also nichts aus Versehen. Wie lange die Taste gehalten werden muss (standardmäßig 1,5 Sekunden), änderst du in den Einstellungen.",
            "Stelle **Automatisch beenden** auf 30 Sekunden bis 5 Minuten, damit es von selbst endet. Auch mit **Bis du beendest** ist nach 15 Minuten Schluss.",
            "Reagiert die App nicht mehr, hebt macOS die Sperre auf und die Tastatur funktioniert wieder.",
            "Ein-/Aus-Taste und Touch ID lassen sich nicht blockieren. Das Trackpad funktioniert weiter.",
        ],
    ),
)

# 1.3에서 나뉜 매직 플러그인의 안내 (docs/plugins/<언어>/magic.md)
MAGIC = dict(
    note="Seit Magic Notch 1.3 ist dieses Plug-in in drei Plug-ins aufgeteilt.",
    th_old="Altes Magie", th_new="Ab 1.3",
    auto="Beim Update auf 1.3 werden die Plug-ins der Funktionen, die du benutzt hast, mit deinen Einstellungen installiert, und das Plug-in Magie wird entfernt. War Magie ausgeschaltet, wird es nur entfernt – installiere, was du brauchst, aus dem Plug-in-Store. Magic Notch 1.0–1.2 kann das Plug-in Magie weiter verwenden.",
)
