<p align="center"><a href="../en/memo.md">English</a> · <a href="../ko/memo.md">한국어</a> · <a href="../ja/memo.md">日本語</a> · <a href="../zh-Hans/memo.md">简体中文</a> · <a href="../zh-Hant/memo.md">繁體中文</a> · <a href="../es/memo.md">Español</a> · <b>Français</b> · <a href="../de/memo.md">Deutsch</a> · <a href="../pt-BR/memo.md">Português</a> · <a href="../ru/memo.md">Русский</a></p>

# Mémo

**Notez ou dictez de courts mémos avec le bouton Mémo de l’encoche ou avec ⌃⌥N.**

> Installez-le d’un clic droit sur l’icône de la barre des menus → **Boutique de plug-ins…** → **Mémo** → **Installer l’extension**.

Notez une idée directement dans l’encoche, sans changer d’app ni ouvrir de fenêtre.

- **Bouton Mémo à gauche de l’épingle :** ouvrez l’encoche et cliquez dessus pour voir vos mémos. Appuyez sur **⌃⌥N** pour les ouvrir de n’importe où
- **Grande zone d’écriture:** Les notes longues s’affichent sur plusieurs lignes à gauche et ⌥Retour va à la ligne. Choisissez dans l’encoche si elle se ferme après l’enregistrement
- **Retour pour enregistrer :** saisissez un court mémo et appuyez sur Retour ; il s’ajoute en haut. Pendant la saisie, l’encoche reste ouverte même si le pointeur s’éloigne
- **Copier, modifier, supprimer :** survolez un mémo pour voir les boutons. Double-cliquez pour modifier ; une suppression peut être annulée pendant quelques secondes
- **Dictée :** cliquez sur le micro du champ de saisie et parlez, le texte s’écrit tout seul. Tout se fait sur votre Mac ; le modèle vocal de chaque langue se télécharge une fois
- **Export en texte :** exportez tous les mémos dans un fichier texte depuis les Réglages
- Les notes restent sur ce Mac. Les autorisations micro et reconnaissance vocale ne sont demandées qu’à la première dictée
- Nécessite Magic Notch 1.3.0 ou ultérieur

## Captures d’écran

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/1-notch.jpg" alt="Une grande zone d’écriture à côté de vos notes"><br>
  <sub>Une grande zone d’écriture à côté de vos notes</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/2-settings.jpg" alt="Raccourci, langue de dictée et export"><br>
  <sub>Raccourci, langue de dictée et export</sub>
</p>

## Utilisation

1. Ouvrez l’encoche et cliquez sur le bouton Mémo à gauche de l’épingle, dans la barre du haut. Vous pouvez aussi appuyer sur `⌃⌥N` depuis n’importe où. L’ordre des boutons de la barre du haut se règle dans **Réglages → Apparence → Boutons de la barre du haut**.
2. Saisissez un mémo et appuyez sur Retour. Il s’ajoute en haut de la liste. Pendant la saisie, l’encoche reste ouverte même si le pointeur s’en éloigne.
3. Pour parler plutôt que taper, cliquez sur le micro du champ de saisie et parlez, puis recliquez sur le micro ou appuyez sur Retour.
4. Survolez un mémo pour le copier, le modifier ou le supprimer. Un double-clic ou le menu contextuel permettent aussi de le modifier.

## Raccourcis

| Raccourci | Action |
|---|---|
| `⌃⌥N` | Ouvrir Mémo |

Ce sont les raccourcis par défaut. Modifiez-les ou désactivez-les dans **Réglages → Raccourcis clavier**, qui signale aussi un conflit avec un raccourci macOS.

## Réglages

Ouvrez **Réglages → Mémo**. Les valeurs par défaut sont indiquées ci-dessous.

| Réglage | Par défaut |
|---|---|
| Ouvrir Mémo avec un raccourci | Activé |
| Fermer l’encoche après l’enregistrement | Désactivé |
| Afficher le bouton de dictée | Activé |
| Langue de dictée | Suivre la langue du Mac |

## Autorisations

Les autorisations **Micro** et **Reconnaissance vocale** ne sont demandées qu’à la première dictée. Taper du texte ne demande aucune autorisation.

## Bon à savoir

- Les mémos sont enregistrés uniquement sur ce Mac, dans `~/Library/Application Support/MagicNotch/Memo/memos.json`, et ne sont jamais envoyés ailleurs. Seul votre compte peut lire ce fichier.
- La dictée utilise la reconnaissance vocale d’Apple sur ce Mac ; l’audio n’est jamais enregistré ni envoyé. Le modèle vocal de chaque langue se télécharge une seule fois, la première fois. Vous pouvez dicter jusqu’à 2 minutes d’affilée. Choisissez la langue dans **Réglages → Mémo → Langue de dictée**.
- Après la suppression d’un mémo, **Annuler** s’affiche en bas pendant quelques secondes. **Réglages → Mémo → Tout supprimer** est définitif.
- **Réglages → Mémo → Exporter en fichier texte** enregistre tous les mémos avec leur date dans un fichier texte.
- Ce que vous étiez en train d’écrire est conservé quand l’encoche se ferme. Appuyez sur Échap pour la fermer.
- Nécessite Magic Notch 1.3.0 ou ultérieur. Mettez à jour d’un clic droit sur l’icône de la barre des menus → **Rechercher des mises à jour…**.

---

Autres plug-ins: [Ajustement des fenêtres](windowsnap.md) · [Barre des menus épurée](menubartidy.md) · [Capture](capture.md) · [Compression](compress.md) · [Anti-veille](keepawake.md) · [Chronomètre](stopwatch.md) · [Moniteur système](systemmonitor.md) · [Compagnon de barre des menus](buddy.md) · [Batterie](battery.md) · [Convertir des fichiers](convert.md) · [Nettoyage du clavier](keyclean.md) · [Espace de travail](workspace.md) · [Proximité de l’iPhone](proximity.md) · [Sons d’événements](eventsounds.md)

[Tous les plug-ins](README.md) · [README de Magic Notch](../../../docs/i18n/README.fr.md)
