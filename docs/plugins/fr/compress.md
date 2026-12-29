<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <b>Français</b> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# Compression

**Des zip qui s’ouvrent proprement sous Windows, et des zip Windows sans noms illisibles.**

> Installez-le d’un clic droit sur l’icône de la barre des menus → **Boutique de plug-ins…** → **Compression** → **Installer l’extension**.

Corrige les zip créés sur Mac qui s’affichent mal sous Windows, et les zip de Windows dont les noms se cassent sur Mac.

- **Zip compatibles Windows :** noms en UTF-8 et normalisés (NFC), caractères interdits sous Windows remplacés, sans .DS_Store, __MACOSX ni fichiers ._
- **Extraction propre :** détecte et extrait correctement les zip Windows aux noms coréens, japonais ou chinois
- **Réparation des noms :** rétablit les noms qu’Utilitaire d’archive a laissés en « ∫∏∞Ìº≠ »
- **Nombreux formats :** extrait aussi 7z, rar, tar, gz, bz2, xz, iso, cab, lzh et les zip protégés par mot de passe
- Déposez les fichiers dans la fenêtre de compression, cliquez droit dans l’étagère ou choisissez **Ouvrir avec → Magic Notch** dans le Finder
- Aucune autorisation requise

## Captures d’écran

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="Déposez pour compresser ou extraire"><br>
  <sub>Déposez pour compresser ou extraire</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Noms illisibles des zip Windows, corrigés"><br>
  <sub>Noms illisibles des zip Windows, corrigés</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="Encodage, fichiers Mac et emplacement"><br>
  <sub>Encodage, fichiers Mac et emplacement</sub>
</p>

## Utilisation

1. Cliquez droit sur l’icône de la barre des menus → **Compression** → **Ouvrir la fenêtre de compression**.
2. Déposez des fichiers ou dossiers sur **Compresser** pour créer un zip compatible Windows, ou sur **Extraire** pour décompresser. Déposez les fichiers aux noms cassés sur **Corriger les noms illisibles**.
3. Vous pouvez aussi faire un clic droit sur un fichier du plateau de fichiers, ou faire un clic droit sur une archive dans le Finder → **Ouvrir avec** → **Magic Notch**.

## Raccourcis

| Raccourci | Action |
|---|---|
| `—` | Ouvrir la fenêtre de compression |

`—` signifie qu’il n’y a pas de raccourci au départ. Définissez-les, modifiez-les ou désactivez-les dans **Réglages → Raccourcis clavier**, qui signale aussi un conflit avec un raccourci macOS.

## Réglages

Ouvrez **Réglages → Compression**. Les valeurs par défaut sont indiquées ci-dessous.

| Réglage | Par défaut |
|---|---|
| Compresser › Encodage des noms de fichiers | UTF-8 (recommandé) |
| Compresser › Exclure les fichiers propres au Mac (.DS_Store, __MACOSX, fichiers ._) | Activé |
| Compresser › Recomposer les lettres séparées (NFC, corrige les accents) | Activé |
| Compresser › Remplacer les caractères interdits sous Windows (: ? *, etc.) | Activé |
| Compresser › Stocker tels quels les fichiers déjà compressés (photos, vidéos) | Activé |
| Extraire › Encodage des noms | Détecter automatiquement |
| Extraire › Exclure les fichiers propres au Mac (.DS_Store, __MACOSX, fichiers ._) | Activé |
| Extraire › Placer l’archive dans la corbeille après l’extraction | Désactivé |
| Emplacement › Enregistrer les résultats | À côté de l’original |
| Emplacement › Afficher dans le Finder une fois terminé | Activé |

## Autorisations

Aucune.

## Bon à savoir

- Pourquoi les noms se cassent : beaucoup d’outils Windows écrivent les noms dans la page de codes locale (CP949 pour le coréen, Shift_JIS pour le japonais, GBK ou Big5 pour le chinois) sans le signaler, et macOS les lit avec un autre encodage. Le plug-in déduit l’encodage à partir des noms eux-mêmes, en s’aidant des langues de votre Mac. S’il se trompe, choisissez l’encodage dans la fenêtre de compression.
- Du Mac vers Windows : les noms sont écrits en UTF-8 avec les caractères composés (NFC), les caractères interdits sous Windows (`\ / : * ? " < > |`) sont remplacés et les fichiers propres au Mac sont laissés de côté. Si le destinataire utilise un ancien Windows dans une autre langue, choisissez son encodage dans les Réglages.
- Les noms rendus illisibles par l’Utilitaire d’archive, comme « ∫∏∞Ìº≠ », retrouvent leur forme d’origine (« 보고서 »). Les fichiers et dossiers qu’ils contiennent sont corrigés aussi.
- Les zip protégés demandent le mot de passe. Si l’archive ne contient qu’un élément à la racine, il est extrait tel quel ; sinon tout va dans un dossier portant le nom de l’archive.
- La création de 7z, de RAR ou de zip protégés n’est pas encore prise en charge. Ces formats peuvent seulement être extraits.

---

Autres plug-ins: [Ajustement des fenêtres](windowsnap.md) · [Barre des menus épurée](menubartidy.md) · [Capture](capture.md) · [Mémo](memo.md) · [Anti-veille](keepawake.md) · [Chronomètre](stopwatch.md) · [Moniteur système](systemmonitor.md) · [Compagnon de barre des menus](buddy.md) · [Batterie](battery.md) · [Convertir des fichiers](convert.md) · [Nettoyage du clavier](keyclean.md) · [Espace de travail](workspace.md) · [Proximité de l’iPhone](proximity.md) · [Sons d’événements](eventsounds.md)

[Tous les plug-ins](README.md) · [README de Magic Notch](../../../docs/i18n/README.fr.md)
