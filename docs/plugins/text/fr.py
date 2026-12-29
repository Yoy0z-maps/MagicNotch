# Texte des guides des plug-ins (Français)
UI = dict(
    install_line="Installez-le d’un clic droit sur l’icône de la barre des menus → **Boutique de plug-ins…** → **{name}** → **Installer l’extension**.",
    h_shots="Captures d’écran", h_how="Utilisation", h_keys="Raccourcis", th_key="Raccourci", th_action="Action",
    h_settings="Réglages", settings_intro="Ouvrez **Réglages → {name}**. Les valeurs par défaut sont indiquées ci-dessous.",
    th_setting="Réglage", th_default="Par défaut", on="Activé", off="Désactivé",
    h_perms="Autorisations", h_notes="Bon à savoir",
    others="Autres plug-ins", all_plugins="Tous les plug-ins", back="README de Magic Notch",
    th_plugin="Plug-in", th_what="Ce qu’il fait",
    save_folder="Dossier d’enregistrement", desktop="Bureau", clap_toggle="Activer ou désactiver la détection des claquements",
    keys_change='Ce sont les raccourcis par défaut. Modifiez-les ou désactivez-les dans **Réglages → Raccourcis clavier**, qui signale aussi un conflit avec un raccourci macOS.',
    keys_set='`—` signifie qu’il n’y a pas de raccourci au départ. Définissez-les, modifiez-les ou désactivez-les dans **Réglages → Raccourcis clavier**, qui signale aussi un conflit avec un raccourci macOS.',
)

INDEX = dict(
    title="Plug-ins de Magic Notch",
    intro="Les plug-ins ajoutent des fonctions à Magic Notch. Installez seulement ceux qui vous intéressent depuis la Boutique de plug-ins, sans mettre à jour l’app. Chaque guide explique ce que fait le plug-in, avec des captures, des raccourcis et des réglages.",
    h_install="Installer un plug-in",
    install=[
        "Cliquez droit sur la baguette magique dans la barre des menus et choisissez **Boutique de plug-ins…**. (Un clic normal ouvre l’encoche.)",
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
        "Vous utilisiez le plug-in Magie ? Depuis la 1.3, il est divisé en [Espace de travail](workspace.md), [Proximité de l’iPhone](proximity.md) et [Sons d’événements](eventsounds.md) ; à la mise à jour, les plug-ins des fonctions utilisées sont installés avec vos réglages.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Placez les fenêtres en moitiés, quarts ou tiers en les glissant ou avec un raccourci.",
        steps=[
            "Quand on vous le demande, autorisez **Accessibilité** pour Magic Notch (ou cliquez sur **Demander l’autorisation** dans Réglages → Ajustement des fenêtres). C’est nécessaire pour déplacer les fenêtres des autres apps.",
            "Faites glisser une fenêtre par sa barre de titre vers un bord ou un coin de l’écran. Un aperçu montre où elle ira ; relâchez pour la placer.",
            "Ou appuyez sur `⌃⌥` avec une flèche ou une lettre (voir le tableau). Les mêmes dispositions se trouvent dans le menu du clic droit sur l’icône de la barre des menus → Ancrage des fenêtres.",
        ],
        keys_note="Les lettres suivent la forme de l’écran : `U` `I` en haut et `J` `K` en bas pour les quarts ; `D` `F` `G` pour les tiers de gauche à droite ; `E` `R` `T` pour les deux tiers.",
        perms="**Accessibilité**, pour déplacer et redimensionner les fenêtres des autres apps.",
        notes=[
            "Zones de dépôt : le bord gauche ou droit donne une moitié, le bord supérieur agrandit, un coin donne un quart et le bord inférieur un tiers.",
            "`⌃⌥⌫` rend à la fenêtre la taille qu’elle avait avant d’être placée.",
            "Avec plusieurs écrans, `⌃⌥⌘←` et `⌃⌥⌘→` envoient la fenêtre sur l’écran précédent ou suivant.",
            "Si un raccourci ne fait rien, une autre app utilise peut-être la même combinaison. Choisissez-en une autre dans **Réglages → Raccourcis clavier**, ou glissez les fenêtres.",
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
        one="Faites des captures d’écran, annotez-les et enregistrez l’écran.",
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
            "Cliquez droit sur l’icône de la barre des menus → **Compression** → **Ouvrir la fenêtre de compression**.",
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
    workspace=dict(
        one="Ouvrez d’un coup un groupe d’apps et placez chacune sur son écran et à sa place, avec deux claps, un geste de la main ou le menu.",
        steps=[
            "Dans **Réglages → Espace de travail**, sous **Placement des apps**, choisissez les apps à ouvrir et la place de chacune (écran et position : moitié gauche, plein écran…). Safari et Notes y sont au départ, à titre d’exemple.",
            "Cliquez sur **Tester maintenant** pour vérifier que les apps se mettent en place. La première fois, autorisez **Automatisation** et **Accessibilité** quand macOS le demande.",
            "Sous **Déclencheurs**, choisissez comment l’ouvrir : deux claps (micro) ou joindre puis écarter les mains devant la caméra (caméra). Vous pouvez aussi faire un clic droit sur la baguette de la barre des menus → **Ouvrir l’espace de travail maintenant**.",
            "Pour l’ouvrir quand votre iPhone approche, installez aussi le plug-in [Proximité de l’iPhone](proximity.md).",
        ],
        keys_note="Quand la détection des applaudissements est active, `⌃⌥⌘M` la met en pause et la reprend — pratique en réunion ou avec de la musique forte.",
        perms="Il ne demande que ce dont ont besoin les fonctions activées : **Micro** (claps), **Caméra** (geste de la main), **Automatisation** et **Accessibilité** (ouvrir les apps et déplacer leurs fenêtres).",
        notes=[
            "Coller une fenêtre à un bord de l’écran ou la redimensionner avec un raccourci, c’est le plug-in [Ajustement des fenêtres](windowsnap.md). Espace de travail ouvre plusieurs apps d’un coup et les met en place.",
            "La détection des applaudissements ne mesure que le volume. Rien n’est enregistré ni conservé. Si elle rate des claps ou réagit à d’autres sons, changez la sensibilité.",
            "Tant que le geste de la main est activé, la caméra reste allumée (voyant vert). La position des mains n’est analysée que sur ce Mac.",
            "Le placement des apps et les réglages de claps de l’ancien plug-in Magie, de Magic Notch 0.x et de l’app MacMagic sont conservés.",
        ],
    ),
    proximity=dict(
        one="Quand votre iPhone enregistré approche, l’écran en veille se réveille et votre espace de travail s’ouvre.",
        steps=[
            "Dans **Réglages → Proximité de l’iPhone**, sous **Rechercher des appareils à proximité**, cliquez sur **Lancer la recherche**. La première fois, macOS demande l’autorisation **Bluetooth**.",
            "Posez l’iPhone à côté du Mac, choisissez-le dans la liste et cliquez sur **Ajouter**. Si plusieurs appareils n’ont pas de nom, prenez celui au signal le plus fort (le nombre le plus proche de 0).",
            "Sous **Quand il approche**, choisissez la **Distance de détection** et activez ou non les actions (**Réveiller l’écran en veille**, **Ouvrir l’espace de travail**).",
        ],
        perms="Seulement le **Bluetooth**, pour écouter la force du signal des appareils proches.",
        notes=[
            "Un iPhone déjà à proximité au démarrage de la détection ne compte pas comme une arrivée. L’action se déclenche quand vous partez (signal faible pendant environ une minute) puis revenez.",
            "Après une exécution, rien ne se relance pendant 10 minutes : un signal instable ne rallume pas l’écran et ne rouvre pas les apps sans cesse.",
            "Si l’écran est verrouillé, il se contente de le réveiller, puis ouvre l’espace de travail après le déverrouillage (dans les 3 minutes).",
            "**Ouvrir l’espace de travail** nécessite le plug-in [Espace de travail](workspace.md). Sans lui, seul l’écran se réveille.",
            "L’iPhone change de temps en temps d’adresse Bluetooth. Un iPhone qui a son propre nom est retrouvé par son nom ; s’il affiche toujours « Pas encore vu depuis le lancement », ajoutez-le à nouveau.",
            "Seule la force du signal est écoutée ; aucune info ni position n’est enregistrée ou envoyée. L’iPhone enregistré dans l’ancien plug-in Magie est conservé.",
        ],
    ),
    eventsounds=dict(
        one="Joue le son de votre choix pour le chargeur, la batterie, les appareils Thunderbolt/USB, la veille et plus.",
        steps=[
            "Il est actif dès l’installation. Dans **Réglages → Sons d’événements**, activez ou désactivez chaque événement.",
            "Cliquez sur **Choisir…** pour utiliser votre propre fichier son et sur ▶ pour l’écouter. **Par défaut** revient au son d’origine.",
            "Pour n’entendre que vos sons à la place du son de charge de macOS, activez {chime}.",
        ],
        perms="Aucune autorisation requise.",
        notes=[
            "{chime} ne s’applique que tant que ce plug-in est activé. Désactivez-le, supprimez-le ou quittez Magic Notch et le son de charge revient.",
            "Les événements d’alimentation, d’appareils et de veille ne réveillent le plug-in que lorsque macOS les signale : le laisser activé ne consomme presque pas de batterie.",
            "Les sons et réglages d’activation de l’ancien plug-in Magie et de Magic Notch 0.x sont conservés.",
        ],
    ),
    memo=dict(
        one="Notez ou dictez de courts mémos avec le bouton Mémo de l’encoche ou avec ⌃⌥N.",
        steps=[
            "Ouvrez l’encoche et cliquez sur le bouton Mémo à gauche de l’épingle, dans la barre du haut. Vous pouvez aussi appuyer sur `⌃⌥N` depuis n’importe où. L’ordre des boutons de la barre du haut se règle dans **Réglages → Apparence → Boutons de la barre du haut**.",
            "Saisissez un mémo et appuyez sur Retour. Il s’ajoute en haut de la liste. Pendant la saisie, l’encoche reste ouverte même si le pointeur s’en éloigne.",
            "Pour parler plutôt que taper, cliquez sur le micro du champ de saisie et parlez, puis recliquez sur le micro ou appuyez sur Retour.",
            "Survolez un mémo pour le copier, le modifier ou le supprimer. Un double-clic ou le menu contextuel permettent aussi de le modifier.",
        ],
        perms="Les autorisations **Micro** et **Reconnaissance vocale** ne sont demandées qu’à la première dictée. Taper du texte ne demande aucune autorisation.",
        notes=[
            "Les mémos sont enregistrés uniquement sur ce Mac, dans `~/Library/Application Support/MagicNotch/Memo/memos.json`, et ne sont jamais envoyés ailleurs. Seul votre compte peut lire ce fichier.",
            "La dictée utilise la reconnaissance vocale d’Apple sur ce Mac ; l’audio n’est jamais enregistré ni envoyé. Le modèle vocal de chaque langue se télécharge une seule fois, la première fois. Vous pouvez dicter jusqu’à 2 minutes d’affilée. Choisissez la langue dans **Réglages → Mémo → Langue de dictée**.",
            "Après la suppression d’un mémo, **Annuler** s’affiche en bas pendant quelques secondes. **Réglages → Mémo → Tout supprimer** est définitif.",
            "**Réglages → Mémo → Exporter en fichier texte** enregistre tous les mémos avec leur date dans un fichier texte.",
            "Ce que vous étiez en train d’écrire est conservé quand l’encoche se ferme. Appuyez sur Échap pour la fermer.",
            "Nécessite Magic Notch 1.3.0 ou ultérieur. Mettez à jour d’un clic droit sur l’icône de la barre des menus → **Rechercher des mises à jour…**.",
        ],
    ),
    keepawake=dict(
        one="Garde votre Mac éveillé jusqu’à ce que vous l’arrêtiez, pendant une durée choisie ou tant que certaines apps sont ouvertes.",
        steps=[
            "Ouvrez l’encoche et cliquez sur le bouton tasse dans la barre du haut. Vous pouvez aussi l’activer depuis le menu du clic droit sur la baguette magique de la barre des menus.",
            "Le grand bouton l’active pour la durée par défaut ou le désactive. Cliquez sur ∞, 15 min, 30 min, 1 h, 2 h ou 5 h en dessous pour l’activer pendant cette durée.",
            "Tant qu’il est actif, le temps restant s’affiche à côté de l’encoche repliée. Quand le temps est écoulé ou que vous l’arrêtez, le Mac se met en veille comme d’habitude.",
        ],
        perms="Aucune.",
        notes=[
            "**Déclencheurs d’apps** : choisissez des apps dans les réglages, et le Mac reste éveillé tant qu’elles sont ouvertes (ou seulement au premier plan). Quittez l’app et il se met en veille comme d’habitude. Par exemple, Keynote pendant une présentation.",
            "Sur batterie, il se désactive quand le niveau passe sous le seuil choisi (10 % par défaut) et l’encoche vous prévient. Les déclencheurs d’apps peuvent aussi ne fonctionner que sur secteur.",
            "Avec **Laisser l’écran se mettre en veille**, l’écran s’éteint comme d’habitude et seul le Mac reste éveillé : pratique pour les téléchargements ou la musique.",
            "Fermer l’écran ou choisir Suspendre dans le menu Apple met quand même le Mac en veille.",
        ],
    ),
    stopwatch=dict(
        one="Un chronomètre, un minuteur Pomodoro et un compte à rebours dans l’encoche.",
        steps=[
            "Ouvrez l’encoche et cliquez sur le bouton chronomètre dans la barre du haut.",
            "Choisissez Chronomètre, Pomodoro ou Minuteur et cliquez sur ▶. Le temps continue quand l’encoche se replie.",
            "À la fin d’une phase Pomodoro ou du minuteur, l’encoche vous prévient avec un son. Cliquez sur le temps à côté de l’encoche repliée pour rouvrir cet écran.",
        ],
        perms="Aucune.",
        notes=[
            "Pomodoro alterne 25 minutes de concentration et 5 minutes de courte pause, puis une longue pause de 15 minutes après 4 séances. Durées, séances et démarrage automatique de l’étape suivante se règlent dans les réglages.",
            "Dans le chronomètre, **Tour** enregistre des temps intermédiaires.",
            "La durée du minuteur se choisit dans l’écran de l’encoche (10 minutes par défaut).",
        ],
    ),
    systemmonitor=dict(
        one="Voyez dans l’encoche l’utilisation du CPU, du GPU, de la mémoire, du réseau et du disque, et les apps les plus gourmandes.",
        steps=[
            "Ouvrez l’encoche et cliquez sur le bouton jauge dans la barre du haut.",
            "CPU, GPU, mémoire et réseau s’affichent avec un graphique de la dernière minute. En dessous : espace disque libre, vitesse de lecture et d’écriture, swap et pression mémoire.",
            "À droite, les cinq apps qui utilisent le plus le processeur en ce moment.",
        ],
        perms="Aucune.",
        notes=[
            "Il ne mesure que lorsque cet écran est ouvert dans l’encoche ; le reste du temps, il n’utilise aucune ressource.",
            "Choisissez CPU, mémoire ou débit descendant dans **Afficher à côté de l’encoche refermée** pour mesurer toutes les 2 secondes et l’afficher en permanence à côté de l’encoche repliée.",
            "Les processus d’autres utilisateurs et certains processus système peuvent ne pas apparaître dans la liste.",
            "Rien n’est enregistré ni envoyé.",
        ],
    ),
    buddy=dict(
        one="Un personnage mignon ou une baguette étincelante dans la barre des menus, qui accélère quand le CPU travaille.",
        steps=[
            "Faites un clic droit sur la baguette dans la barre des menus et choisissez un personnage dans **Compagnon de barre des menus**. Si vous gardez la baguette, c’est elle qui reçoit les effets.",
            "Plus le CPU travaille, plus le personnage va vite, avec des effets plus forts au-delà de 20 %, 45 % et 75 %.",
            "Pour voir la baguette et un personnage, choisissez **À côté de la baguette** sous **Afficher** dans les réglages.",
        ],
        perms="Aucune.",
        notes=[
            "Le CPU est mesuré toutes les 2 secondes ; mesure et animation s’arrêtent quand l’écran est en veille.",
            "Si Réduire les animations est activé dans Réglages Système, il reste immobile et seul le niveau d’effet change.",
            "Désactivez ou supprimez le plugin pour retrouver la baguette d’origine.",
        ],
    ),
    battery=dict(
        one="Consultez votre batterie en détail et soyez prévenu quand elle atteint la charge voulue.",
        steps=[
            "Ouvrez l’encoche et cliquez sur le bouton batterie dans la barre du haut. Vous voyez le temps restant, la puissance de l’adaptateur et du système, la température, le nombre de cycles et la capacité maximale.",
            "Quand la batterie atteint votre objectif (80 % par défaut), l’encoche vous prévient avec un son : c’est le moment de débrancher.",
            "Elle vous prévient aussi quand la batterie passe sous un seuil choisi (20 % par défaut) ou dépasse une température (40 °C par défaut).",
        ],
        perms="Aucune.",
        notes=[
            "Ce module ne coupe ni ne modifie jamais la charge lui-même. Depuis macOS 26.4, vous pouvez fixer une limite de charge de 80 à 100 % dans **Réglages Système → Batterie → ⓘ à côté de Recharge**, et le module lit et affiche cette limite. **Modifier la limite…** ouvre ce réglage.",
            "Quand la recharge est en pause à la limite, vous voyez par exemple « Recharge en pause à 85 % ».",
            "Par défaut, **Afficher à côté de l’encoche refermée** montre le niveau de batterie seulement pendant la charge. Vous pouvez l’afficher en permanence ou le désactiver.",
            "Les informations de la batterie sont seulement lues sur ce Mac ; rien n’est enregistré ni envoyé.",
        ],
    ),
    convert=dict(
        one="Convertit les photos et vidéos du Mac comme HEIC, WebP et MOV en JPG, PNG, MP4 ou GIF lisibles partout.",
        steps=[
            "Cliquez droit sur une photo ou une vidéo dans le plateau de fichiers et choisissez **Convertir en JPG** ou une autre option.",
            "Ou cliquez droit sur la baguette magique de la barre des menus → **Convertir des fichiers…** pour ouvrir la fenêtre, puis déposez-y les fichiers. Choisissez en haut de la fenêtre en quoi convertir les photos et les vidéos.",
            "L’original reste intact et un nouveau fichier du même nom est créé. Si le nom est déjà pris, un numéro est ajouté.",
        ],
        perms="Aucune.",
        notes=[
            "Photos : convertit HEIC, WebP, AVIF, JPEG XL, RAW et plus en JPG ou PNG. La rotation est appliquée à l’image et les infos comme la date de prise de vue sont conservées. La localisation (GPS) est retirée par défaut. Les zones transparentes deviennent blanches en JPG.",
            "Vidéos : convertit les MOV HEVC et ProRes de l’iPhone en MP4 H.264/AAC lisibles sous Windows, Android et sur le web. Les GIF utilisent les 30 premières secondes.",
            "Les nouveaux fichiers vont dans le même dossier que l’original et sont ajoutés au plateau de fichiers à la fin. Modifiez **Enregistrer dans** dans les réglages.",
            "Tout se passe sur ce Mac ; aucun fichier n’est envoyé.",
        ],
    ),
    keyclean=dict(
        one="Bloque toutes les touches pendant que vous nettoyez le clavier, pour que rien ne se passe quoi que vous tapiez.",
        steps=[
            "Autorisez d’abord l’accès **Accessibilité** pour Magic Notch, depuis la fenêtre qui s’affiche après l’installation ou avec **Autoriser…** dans Réglages → Nettoyage du clavier.",
            "Ouvrez l’encoche, cliquez sur le bouton clavier dans la barre du haut, puis sur **Démarrer le nettoyage**. Vous pouvez aussi démarrer depuis le menu du clic droit sur la baguette magique.",
            "Quand l’écran s’assombrit, nettoyez le clavier. Une fois fini, maintenez avec le trackpad le bouton **Maintenez pour terminer** à l’écran.",
        ],
        perms="**Accessibilité** : nécessaire pour bloquer les touches.",
        notes=[
            "Le clavier ne peut pas arrêter le nettoyage, donc pas d’arrêt accidentel en essuyant. La durée d’appui sur le bouton (1,5 seconde par défaut) se règle dans les réglages.",
            "Réglez **Terminer automatiquement** entre 30 secondes et 5 minutes pour qu’il s’arrête seul. Même avec **Jusqu’à ce que vous terminiez**, il s’arrête au bout de 15 minutes.",
            "Si l’app ne répond plus, macOS lève le blocage et le clavier refonctionne.",
            "Le bouton d’alimentation et Touch ID ne peuvent pas être bloqués. Le trackpad reste utilisable.",
        ],
    ),
)

# 1.3에서 나뉜 매직 플러그인의 안내 (docs/plugins/<언어>/magic.md)
MAGIC = dict(
    note="Depuis Magic Notch 1.3, ce plug-in est divisé en trois plug-ins.",
    th_old="Ancienne Magie", th_new="Depuis la 1.3",
    auto="En passant à la 1.3, les plug-ins des fonctions que vous utilisiez sont installés avec vos réglages et le plug-in Magie est supprimé. S’il était désactivé, il est seulement supprimé : installez ce qu’il vous faut depuis la boutique de plug-ins. Magic Notch 1.0–1.2 peut continuer à utiliser le plug-in Magie.",
)
