# Texte des guides des plug-ins (Français)
UI = dict(
    install_line="Installez-le depuis l’icône de la barre des menus → **Boutique de plug-ins…** → **{name}** → **Installer l’extension**.",
    h_shots="Captures d’écran", h_how="Utilisation", h_keys="Raccourcis", th_key="Raccourci", th_action="Action",
    h_settings="Réglages", settings_intro="Ouvrez **Réglages → {name}**. Les valeurs par défaut sont indiquées ci-dessous.",
    th_setting="Réglage", th_default="Par défaut", on="Activé", off="Désactivé",
    h_perms="Autorisations", h_notes="Bon à savoir",
    others="Autres plug-ins", all_plugins="Tous les plug-ins", back="README de Magic Notch",
    th_plugin="Plug-in", th_what="Ce qu’il fait",
    save_folder="Dossier d’enregistrement", desktop="Bureau", clap_toggle="Activer ou désactiver la détection des claquements",
)

INDEX = dict(
    title="Plug-ins de Magic Notch",
    intro="Les plug-ins ajoutent des fonctions à Magic Notch. Installez seulement ceux qui vous intéressent depuis la Boutique de plug-ins, sans mettre à jour l’app. Chaque guide explique ce que fait le plug-in, avec des captures, des raccourcis et des réglages.",
    h_install="Installer un plug-in",
    install=[
        "Cliquez sur la baguette magique dans la barre des menus et choisissez **Boutique de plug-ins…**.",
        "Choisissez un plug-in, ou cherchez par nom ou par ce que vous voulez faire (par exemple « zip » ou « capture »). Chaque plug-in a une description et des captures.",
        "Cliquez sur **Installer l’extension**. Le plug-in s’active aussitôt. S’il a besoin de l’Accessibilité ou de l’Enregistrement de l’écran, une fenêtre d’autorisations s’ouvre juste après l’installation : cliquez sur **Autoriser…** et macOS vous le demande ou ouvre la section correspondante des Réglages Système. Les autres autorisations, comme le micro ou la caméra, sont demandées par macOS à la première utilisation de la fonction.",
    ],
    manage="Pour désactiver un plug-in, ouvrir ses réglages ou le retirer, utilisez la Boutique de plug-ins ou **Réglages → Plug-ins**. Les réglages de chaque plug-in apparaissent dans la barre latérale des Réglages, sous son nom.",
    h_updates="Mises à jour",
    updates="Magic Notch vérifie les mises à jour des plug-ins une fois par jour et les télécharge en arrière-plan (désactivable dans Réglages → Plug-ins). Une mise à jour téléchargée s’applique à la prochaine ouverture de Magic Notch. Seuls les plug-ins signés par le développeur de Magic Notch sont installés, après vérification.",
    h_trouble="En cas de problème",
    trouble=[
        "Maintenez ⌥ (Option) en ouvrant Magic Notch pour démarrer sans aucun plug-in. Désactivez ou retirez ensuite le plug-in dans Réglages → Plug-ins.",
        "Si Magic Notch se ferme pendant le chargement d’un plug-in, ce plug-in est désactivé automatiquement à la prochaine ouverture et l’encoche vous indique lequel.",
        "Vous venez de la 0.x ? Si vous utilisiez les fonctions Magie intégrées, le plug-in Magie est installé pour vous, avec vos réglages.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Placez les fenêtres en moitiés, quarts ou tiers en les glissant ou avec un raccourci.",
        steps=[
            "Quand on vous le demande, autorisez **Accessibilité** pour Magic Notch (ou cliquez sur **Demander l’autorisation** dans Réglages → Ajustement des fenêtres). C’est nécessaire pour déplacer les fenêtres des autres apps.",
            "Faites glisser une fenêtre par sa barre de titre vers un bord ou un coin de l’écran. Un aperçu montre où elle ira ; relâchez pour la placer.",
            "Ou appuyez sur `⌃⌥` avec une flèche ou une lettre (voir le tableau). Les mêmes dispositions se trouvent dans l’icône de la barre des menus → Ancrage des fenêtres.",
        ],
        keys_note="Les lettres suivent la forme de l’écran : `U` `I` en haut et `J` `K` en bas pour les quarts ; `D` `F` `G` pour les tiers de gauche à droite ; `E` `R` `T` pour les deux tiers.",
        perms="**Accessibilité**, pour déplacer et redimensionner les fenêtres des autres apps.",
        notes=[
            "Zones de dépôt : le bord gauche ou droit donne une moitié, le bord supérieur agrandit, un coin donne un quart et le bord inférieur un tiers.",
            "`⌃⌥⌫` rend à la fenêtre la taille qu’elle avait avant d’être placée.",
            "Avec plusieurs écrans, `⌃⌥⌘←` et `⌃⌥⌘→` envoient la fenêtre sur l’écran précédent ou suivant.",
            "Si les Réglages indiquent qu’un raccourci n’a pas pu être enregistré, une autre app l’utilise déjà. Modifiez-le dans cette app ou glissez les fenêtres.",
        ],
    ),
    menubartidy=dict(
        one="Cachez derrière une flèche les icônes de la barre des menus que vous utilisez peu.",
        steps=[
            "Après l’installation, une flèche apparaît à gauche de la baguette magique dans la barre des menus. Sous macOS 26, un séparateur (|) apparaît aussi.",
            "Maintenez ⌘ et faites glisser les icônes à masquer à gauche de la flèche. Sous macOS 27, vous pouvez aussi les activer dans la liste **Apps à masquer** de **Réglages → Barre des menus**. Sous macOS 26, faites-les glisser à gauche du séparateur.",
            "Cliquez sur la flèche pour les masquer. Cliquez à nouveau pour les afficher.",
        ],
        perms="Sous macOS 27, l’autorisation **Accessibilité** sert à lire la position des icônes et les apps qui ont une icône dans la barre des menus. Inutile sous macOS 26.",
        notes=[
            "Sous macOS 27, les icônes masquées quittent complètement la barre des menus. Une app ouverte pendant ce temps reste visible, sauf si elle figure dans Apps à masquer.",
            "Quand la barre des menus est pleine, macOS range les icônes en trop dans son bouton «. Si la flèche s’y retrouve aussi, cliquez sur « puis sur la flèche, ou utilisez la liste Apps à masquer des réglages.",
            "Sous macOS 27, Magic Notch doit se trouver dans le dossier Applications pour masquer des icônes.",
            "Les éléments propres à macOS, comme l’horloge ou le Centre de contrôle, ne sont jamais masqués. Ceux que macOS affiche un moment, comme l’indicateur du mode Jeu, peuvent aussi disparaître tant que les icônes sont masquées.",
            "Sous macOS 26, gardez le séparateur à gauche de la flèche. Seules les icônes à gauche du séparateur sont masquées.",
            "Une fois affichées, les icônes se masquent d’elles-mêmes au bout de 10 secondes. Si le pointeur est sur la barre des menus, le délai s’allonge un peu. Modifiez le délai ou désactivez-le dans les réglages.",
            "L’encoche ne s’ouvre pas pendant que vous faites glisser des icônes de la barre des menus ou des fenêtres. Elle s’ouvre seulement pour des fichiers ou du texte.",
        ],
    ),
    capture=dict(
        one="Captures d’écran, annotations et enregistrement de l’écran, façon CleanShot.",
        extra_shots=[("../../screenshots/{code}/capture.jpg", "L’éditeur : flèches, numéros, texte, surlignage, flou et masquage")],
        steps=[
            "La première fois, activez Magic Notch dans **Réglages Système → Confidentialité et sécurité → Enregistrement de l’écran et de l’audio du système**, puis rouvrez Magic Notch.",
            "Appuyez sur `⌥⇧4` et faites glisser pour capturer une zone. `⌥⇧5` capture une fenêtre et `⌥⇧3` tout l’écran.",
            "Un aperçu rapide apparaît dans le coin. Copiez, enregistrez, modifiez ou épinglez la capture, ou faites-la glisser directement dans une autre app. Double-cliquez pour la modifier.",
            "Appuyez sur `⌥⇧7` pour enregistrer l’écran. Pour arrêter, cliquez sur le minuteur rouge de la barre des menus ou appuyez de nouveau sur `⌥⇧7`.",
        ],
        perms="**Enregistrement de l’écran et de l’audio du système** (obligatoire). **Micro** et **Caméra** seulement si vous les ajoutez aux enregistrements. **Accessibilité** seulement pour le défilement automatique et l’affichage des touches.",
        notes=[
            "Éditeur : flèches, lignes, rectangles, ellipses, texte, numéros, surligneur, flou et masquage. **Arrière-plan** ajoute une marge, un dégradé, des coins arrondis et une ombre. Maj pour des traits droits, glisser avec ⌘ pour déplacer, Supprimer pour effacer, ⌘Z pour annuler.",
            "Capture avec défilement (`⌥⇧6`) : choisissez une zone, puis faites défiler lentement vers le bas dans le cadre rouge. Avec l’Accessibilité autorisée, le défilement peut être automatique. Appuyez de nouveau sur `⌥⇧6` pour terminer.",
            "Les captures épinglées flottent au-dessus des autres fenêtres. Faites défiler pour zoomer, double-cliquez pour fermer et activez le clic traversant pour travailler en dessous.",
            "Après l’enregistrement, coupez le début et la fin ou exportez un GIF depuis l’aperçu rapide. ⌥-cliquez sur le minuteur rouge pour abandonner l’enregistrement.",
            "`⌥⇧8` copie le texte de la zone choisie (OCR). `⌥⇧9` copie la couleur sous le pointeur en code hexadécimal.",
            "Les captures sont enregistrées en PNG sur le Bureau. Choisissez un autre dossier dans les Réglages. Si l’enregistrement automatique est désactivé, seul **Enregistrer** dans l’aperçu rapide crée un fichier.",
        ],
    ),
    compress=dict(
        one="Des zip qui s’ouvrent proprement sous Windows, et des zip Windows sans noms illisibles.",
        steps=[
            "Cliquez sur l’icône de la barre des menus → **Compression** → **Ouvrir la fenêtre de compression**.",
            "Déposez des fichiers ou dossiers sur **Compresser** pour créer un zip compatible Windows, ou sur **Extraire** pour décompresser. Déposez les fichiers aux noms cassés sur **Corriger les noms illisibles**.",
            "Vous pouvez aussi faire un clic droit sur un fichier du plateau de fichiers, ou faire un clic droit sur une archive dans le Finder → **Ouvrir avec** → **Magic Notch**.",
        ],
        perms="Aucune.",
        notes=[
            "Pourquoi les noms se cassent : beaucoup d’outils Windows écrivent les noms dans la page de codes locale (CP949 pour le coréen, Shift_JIS pour le japonais, GBK ou Big5 pour le chinois) sans le signaler, et macOS les lit avec un autre encodage. Le plug-in déduit l’encodage à partir des noms eux-mêmes, en s’aidant des langues de votre Mac. S’il se trompe, choisissez l’encodage dans la fenêtre de compression.",
            "Du Mac vers Windows : les noms sont écrits en UTF-8 avec les caractères composés (NFC), les caractères interdits sous Windows (`\\ / : * ? \" < > |`) sont remplacés et les fichiers propres au Mac sont laissés de côté. Si le destinataire utilise un ancien Windows dans une autre langue, choisissez son encodage dans les Réglages.",
            "Les noms rendus illisibles par l’Utilitaire d’archive, comme « ∫∏∞Ìº≠ », retrouvent leur forme d’origine (« 보고서 »). Les fichiers et dossiers qu’ils contiennent sont corrigés aussi.",
            "Les zip protégés demandent le mot de passe. Si l’archive ne contient qu’un élément à la racine, il est extrait tel quel ; sinon tout va dans un dossier portant le nom de l’archive.",
            "La création de 7z, de RAR ou de zip protégés n’est pas encore prise en charge. Ces formats peuvent seulement être extraits.",
        ],
    ),
    magic=dict(
        one="Placez les fenêtres d’un claquement de mains, avec votre iPhone ou d’un geste, et jouez des sons lors d’événements.",
        steps=[
            "Ouvrez **Réglages → Magie**. Les sons d’événements et la disposition des fenêtres restent désactivés tant que vous ne les activez pas.",
            "Dans **Disposition des fenêtres**, choisissez quelle app va où sur chaque écran, puis essayez avec **Tester maintenant**.",
            "Choisissez le déclencheur : deux claquements de mains, l’approche de votre iPhone enregistré, ou joindre puis écarter les mains devant la caméra.",
            "Dans **Sons**, choisissez un son pour des événements comme le branchement du chargeur, une batterie faible, la connexion d’un appareil Thunderbolt ou la mise en veille de l’écran.",
        ],
        perms="Demandées seulement pour les fonctions activées : **Micro** (claquements), **Bluetooth** (proximité de l’iPhone), **Caméra** (geste des mains), **Automatisation** et **Accessibilité** (déplacer les fenêtres des autres apps).",
        notes=[
            "La détection des claquements mesure seulement le volume du son. Rien n’est enregistré ni conservé. Modifiez la sensibilité si elle rate des claquements ou réagit à d’autres bruits.",
            "Pour la proximité, cliquez sur **Rechercher des appareils à proximité** et choisissez votre iPhone. Cela fonctionne en Bluetooth même quand l’écran est en veille.",
            "Le geste des mains garde la caméra allumée (voyant vert) tant qu’il est activé. La position des mains est analysée uniquement sur ce Mac.",
            "{chime} modifie un réglage de macOS. Pour retrouver le son de charge, désactivez cette option avant de retirer le plug-in.",
            "Les réglages de Magic Notch 0.x et de l’app MacMagic sont conservés.",
        ],
    ),
    memo=dict(
        one='Notez de courts mémos avec le bouton Mémo de l’encoche ou avec ⌃⌥N.',
        steps=[
            'Ouvrez l’encoche et cliquez sur le bouton Mémo à gauche de l’épingle, dans la barre du haut. Vous pouvez aussi appuyer sur `⌃⌥N` depuis n’importe où.',
            'Saisissez un mémo et appuyez sur Retour. Il s’ajoute en haut de la liste. Pendant la saisie, l’encoche reste ouverte même si le pointeur s’en éloigne.',
            'Survolez un mémo pour le copier, le modifier ou le supprimer. Un double-clic ou le menu contextuel permettent aussi de le modifier.',
        ],
        perms='Aucune.',
        notes=[
            'Les mémos sont enregistrés uniquement sur ce Mac, dans `~/Library/Application Support/MagicNotch/Memo/memos.json`, et ne sont jamais envoyés ailleurs. Seul votre compte peut lire ce fichier.',
            'Après la suppression d’un mémo, **Annuler** s’affiche en bas pendant quelques secondes. **Réglages → Mémo → Tout supprimer** est définitif.',
            '**Réglages → Mémo → Exporter en fichier texte** enregistre tous les mémos avec leur date dans un fichier texte.',
            'Ce que vous étiez en train d’écrire est conservé quand l’encoche se ferme. Appuyez sur Échap pour la fermer.',
            'Nécessite Magic Notch 1.2.0 ou ultérieur. Mettez à jour depuis l’icône de la barre des menus → **Rechercher des mises à jour…**.',
        ],
    ),
)
