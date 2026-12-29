<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <b>Français</b> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# Proximité de l’iPhone

**Quand votre iPhone enregistré approche, l’écran en veille se réveille et votre espace de travail s’ouvre.**

> Installez-le d’un clic droit sur l’icône de la barre des menus → **Boutique de plug-ins…** → **Proximité de l’iPhone** → **Installer l’extension**.

Votre Mac remarque quand vous revenez.

- **Enregistrez votre iPhone :** cherchez les appareils proches dans Réglages et choisissez le vôtre
- **Réveillez l’écran :** quand votre iPhone enregistré approche, l’écran en veille se rallume
- **Ouvrez votre espace de travail :** avec le plug-in Espace de travail, vos apps s’ouvrent — après le déverrouillage si l’écran était verrouillé
- **Distance :** sur le bureau, dans la même pièce ou près de la porte
- Ignore un iPhone déjà proche au démarrage et se met en pause 10 minutes après chaque exécution
- N’écoute que la force du signal Bluetooth ; aucune info ni position n’est enregistrée ou envoyée
- Demande l’autorisation Bluetooth

## Captures d’écran

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="Revenez avec votre iPhone, l’écran s’allume"><br>
  <sub>Revenez avec votre iPhone, l’écran s’allume</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="Enregistrez votre iPhone et choisissez la distance"><br>
  <sub>Enregistrez votre iPhone et choisissez la distance</sub>
</p>

## Utilisation

1. Dans **Réglages → Proximité de l’iPhone**, sous **Rechercher des appareils à proximité**, cliquez sur **Lancer la recherche**. La première fois, macOS demande l’autorisation **Bluetooth**.
2. Posez l’iPhone à côté du Mac, choisissez-le dans la liste et cliquez sur **Ajouter**. Si plusieurs appareils n’ont pas de nom, prenez celui au signal le plus fort (le nombre le plus proche de 0).
3. Sous **Quand il approche**, choisissez la **Distance de détection** et activez ou non les actions (**Réveiller l’écran en veille**, **Ouvrir l’espace de travail**).

## Réglages

Ouvrez **Réglages → Proximité de l’iPhone**. Les valeurs par défaut sont indiquées ci-dessous.

| Réglage | Par défaut |
|---|---|
| Quand il approche › Distance de détection | Même pièce |
| Quand il approche › Réveiller l’écran en veille | Activé |
| Quand il approche › Ouvrir l’espace de travail | Activé |

## Autorisations

Seulement le **Bluetooth**, pour écouter la force du signal des appareils proches.

## Bon à savoir

- Un iPhone déjà à proximité au démarrage de la détection ne compte pas comme une arrivée. L’action se déclenche quand vous partez (signal faible pendant environ une minute) puis revenez.
- Après une exécution, rien ne se relance pendant 10 minutes : un signal instable ne rallume pas l’écran et ne rouvre pas les apps sans cesse.
- Si l’écran est verrouillé, il se contente de le réveiller, puis ouvre l’espace de travail après le déverrouillage (dans les 3 minutes).
- **Ouvrir l’espace de travail** nécessite le plug-in [Espace de travail](workspace.md). Sans lui, seul l’écran se réveille.
- L’iPhone change de temps en temps d’adresse Bluetooth. Un iPhone qui a son propre nom est retrouvé par son nom ; s’il affiche toujours « Pas encore vu depuis le lancement », ajoutez-le à nouveau.
- Seule la force du signal est écoutée ; aucune info ni position n’est enregistrée ou envoyée. L’iPhone enregistré dans l’ancien plug-in Magie est conservé.

---

Autres plug-ins: [Ajustement des fenêtres](windowsnap.md) · [Barre des menus épurée](menubartidy.md) · [Capture](capture.md) · [Compression](compress.md) · [Mémo](memo.md) · [Anti-veille](keepawake.md) · [Chronomètre](stopwatch.md) · [Moniteur système](systemmonitor.md) · [Compagnon de barre des menus](buddy.md) · [Batterie](battery.md) · [Convertir des fichiers](convert.md) · [Nettoyage du clavier](keyclean.md) · [Espace de travail](workspace.md) · [Sons d’événements](eventsounds.md)

[Tous les plug-ins](README.md) · [README de Magic Notch](../../../docs/i18n/README.fr.md)
