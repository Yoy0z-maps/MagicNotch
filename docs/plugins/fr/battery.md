<p align="center"><a href="../en/battery.md">English</a> · <a href="../ko/battery.md">한국어</a> · <a href="../ja/battery.md">日本語</a> · <a href="../zh-Hans/battery.md">简体中文</a> · <a href="../zh-Hant/battery.md">繁體中文</a> · <a href="../es/battery.md">Español</a> · <b>Français</b> · <a href="../de/battery.md">Deutsch</a> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# Batterie

**Consultez votre batterie en détail et soyez prévenu quand elle atteint la charge voulue.**

> Installez-le d’un clic droit sur l’icône de la barre des menus → **Boutique de plug-ins…** → **Batterie** → **Installer l’extension**.

Consultez votre batterie en détail et soyez prévenu quand elle atteint la charge voulue.

- **Tous les détails:** Temps restant, puissance de l’adaptateur et du système, température, nombre de cycles et capacité maximale
- **Réglages dans l’encoche:** Changez les seuils d’alerte de charge cible et de batterie faible directement dans l’encoche
- **Alertes de charge:** L’encoche vous prévient avec un son quand la batterie atteint votre objectif (80 % par défaut). Elle signale aussi une batterie faible ou chaude
- **Limite de charge de macOS:** Affiche la limite de charge définie dans macOS et ouvre le réglage pour la modifier
- **À côté de l’encoche repliée:** Affichez le niveau de batterie pendant la charge ou en permanence
- Ce module ne coupe ni ne modifie jamais la charge lui-même. La limite se règle dans les Réglages de macOS
- Aucune autorisation requise
- Nécessite Magic Notch 1.3.0 ou ultérieur

## Captures d’écran

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="Détails de la batterie et alertes dans l’encoche"><br>
  <sub>Détails de la batterie et alertes dans l’encoche</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="Alertes de charge et limite de charge de macOS"><br>
  <sub>Alertes de charge et limite de charge de macOS</sub>
</p>

## Utilisation

1. Ouvrez l’encoche et cliquez sur le bouton batterie dans la barre du haut. Vous voyez le temps restant, la puissance de l’adaptateur et du système, la température, le nombre de cycles et la capacité maximale.
2. Quand la batterie atteint votre objectif (80 % par défaut), l’encoche vous prévient avec un son : c’est le moment de débrancher.
3. Elle vous prévient aussi quand la batterie passe sous un seuil choisi (20 % par défaut) ou dépasse une température (40 °C par défaut).

## Raccourcis

| Raccourci | Action |
|---|---|
| `—` | Ouvrir l’état de la batterie |

`—` signifie qu’il n’y a pas de raccourci au départ. Définissez-les, modifiez-les ou désactivez-les dans **Réglages → Raccourcis clavier**, qui signale aussi un conflit avec un raccourci macOS.

## Réglages

Ouvrez **Réglages → Batterie**. Les valeurs par défaut sont indiquées ci-dessous.

| Réglage | Par défaut |
|---|---|
| Alerte d’objectif de charge | 80% |
| Alerte de batterie faible | 20% |
| Alerte de température | 40 °C |
| Son de l’alerte | Activé |
| Afficher à côté de l’encoche refermée | Pendant la charge |

## Autorisations

Aucune.

## Bon à savoir

- Ce module ne coupe ni ne modifie jamais la charge lui-même. Depuis macOS 26.4, vous pouvez fixer une limite de charge de 80 à 100 % dans **Réglages Système → Batterie → ⓘ à côté de Recharge**, et le module lit et affiche cette limite. **Modifier la limite…** ouvre ce réglage.
- Quand la recharge est en pause à la limite, vous voyez par exemple « Recharge en pause à 85 % ».
- Par défaut, **Afficher à côté de l’encoche refermée** montre le niveau de batterie seulement pendant la charge. Vous pouvez l’afficher en permanence ou le désactiver.
- Les informations de la batterie sont seulement lues sur ce Mac ; rien n’est enregistré ni envoyé.

---

Autres plug-ins: [Ajustement des fenêtres](windowsnap.md) · [Barre des menus épurée](menubartidy.md) · [Capture](capture.md) · [Compression](compress.md) · [Mémo](memo.md) · [Anti-veille](keepawake.md) · [Chronomètre](stopwatch.md) · [Moniteur système](systemmonitor.md) · [Compagnon de barre des menus](buddy.md) · [Convertir des fichiers](convert.md) · [Nettoyage du clavier](keyclean.md) · [Espace de travail](workspace.md) · [Proximité de l’iPhone](proximity.md) · [Sons d’événements](eventsounds.md)

[Tous les plug-ins](README.md) · [README de Magic Notch](../../../docs/i18n/README.fr.md)
