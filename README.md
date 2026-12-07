# Callisthénie — version iPhone

Même appli que la version Android : les pages HTML de
[CallisthenieAppUniverselle](https://github.com/Titi74-prog/CallisthenieAppUniverselle)
(`app/src/main/assets/`) sont reprises telles quelles par `setup.sh` (une seule
source pour les deux plateformes), dans une coque
Swift qui fournit le même pont `App` (réglages, copier/coller, partage, widget).

| Android | iPhone |
|---|---|
| WebView plein écran | WKWebView, écran toujours allumé |
| `App.getPref / setPref` (SharedPreferences) | même API, stockée dans un App Group |
| `App.copyText / pasteText / shareText` | presse-papiers iOS / feuille de partage |
| Widget 4×2 « séance du jour » | widget WidgetKit petit et moyen, change à minuit |
| Bouton retour | balayage depuis le bord gauche |

## Installer sur ton iPhone (Mac nécessaire)

1. Sur le Mac : installer **Xcode** (App Store), puis XcodeGen : `brew install xcodegen`
2. Cloner ce dépôt, puis : `sh setup.sh && xcodegen generate && open Callisthenie.xcodeproj`
   (relancer `sh setup.sh` après chaque modification des pages HTML côté Android)
3. Dans Xcode : *Settings → Accounts* → ajouter ton identifiant Apple.
4. Ouvrir `project.yml` et remplacer `APP_BUNDLE_ID` par un identifiant à toi
   (ex. `com.thierrydelmas.callisthenie`), puis relancer `xcodegen generate`.
5. Dans Xcode, cible **Callisthenie** puis cible **SeanceWidget** → onglet
   *Signing & Capabilities* → *Team* : choisir ton compte.
6. Brancher l'iPhone, l'activer en **mode développeur** (Réglages → Confidentialité et
   sécurité → Mode développeur), le choisir en haut de Xcode et cliquer ▶.
7. Sur l'iPhone : Réglages → Général → VPN et gestion de l'appareil → faire confiance
   à ton compte développeur.
8. Ajouter le widget : appui long sur l'écran d'accueil → **+** → « Callisthénie ».

Avec un compte Apple **gratuit**, l'appli doit être réinstallée depuis Xcode tous les
7 jours (les données sont conservées). Avec le programme développeur (99 €/an), elle
reste valable un an et peut passer par TestFlight.

## Récupérer tes séances depuis Android

Dans l'appli Android : ⚙️ Paramétrer la séance → ⇄ Sauvegarde / transfert → partager
le texte vers l'iPhone, puis l'importer au même endroit dans l'appli iPhone.

## Compilation automatique

`.github/workflows/ios.yml` compile l'appli sur un Mac de GitHub à chaque push
(ou à la main : Actions → Build iOS → Run workflow), et fournit un `.ipa` **non signé** (Actions → Build iOS
→ Artifacts). Il sert à vérifier que tout compile. Il peut aussi être installé sans Mac
avec un outil de signature comme Sideloadly, mais le widget risque alors de ne pas voir
les réglages (App Group non conservé).
