# Suivi des vols — Nador El Aroui

Application pédagogique de consultation de vols. **Nouvelle version Flutter/Dart** avec interface simple, recherche, filtres et fiche de détail.

> Contexte déclaré : stage d’un mois en août 2024. La version Flutter et les améliorations présentes sur cette branche sont une reprise après le stage, en décembre 2026. Elles ne prouvent pas une livraison Flutter en 2024 ni un usage opérationnel par l’aéroport.

## Lancer la version Flutter

Flutter 3.13.2 / Dart 3.1.0 ont été utilisés pour la vérification locale. Les versions des dépendances résolues sont conservées dans `pubspec.lock`.

```sh
cd flutter_app
flutter pub get
flutter run -d chrome --web-renderer html
```

Sous Windows, double-cliquer sur `start-flutter.cmd`. Pour Android : brancher un appareil autorisé, puis lancer `flutter run -d <identifiant>` depuis `flutter_app`. Un APK de débogage a été compilé avec succès avec Java 17 (Gradle 7.5). Son exécution sur un téléphone physique reste à vérifier. Ce fichier de test n’est pas une version signée pour publication sur un magasin.

## Fonctionnalités vérifiées

- Cinq vols fictifs en JSON embarqué, démonstration disponible hors ligne.
- Recherche par vol, compagnie ou aéroport ; filtres arrivée, départ et en vol.
- Sélection d’un vol dans la liste ou sur la carte ; informations de trajet et d’appareil.
- Altitude en pieds, vitesse en nœuds, coordonnées et date d’observation UTC.
- Vue de positions simplifiée hors ligne ; fond OpenStreetMap optionnel avec Internet.
- Interface adaptative téléphone / ordinateur, sans compte ni clé API pour la démonstration.
- Client HTTP optionnel avec timeout et erreurs visibles, via le [contrat JSON](docs/API_CONTRACT.md).

Le fond cartographique est indépendant de la source de vols : une carte en ligne ne transforme pas les vols fictifs en données réelles. Les trajectoires ne sont pas animées artificiellement.

## Captures réelles de la nouvelle version

Les images ci-dessous sont des captures du programme exécuté en décembre 2026. Les vols affichés sont fictifs.

![Application Flutter sur ordinateur : carte et liste de vols fictifs](docs/screenshots/flutter-desktop-map.png)

![Application Flutter sur téléphone : recherche et vue de positions hors ligne](docs/screenshots/flutter-mobile.png)

## Architecture

```text
JSON de démonstration / service HTTP optionnel
                   |
          FlightRepository (chargement)
                   |
            Flight (validation)
                   |
     Interface Flutter : carte, liste, détails
```

La source historique Python se trouve dans `flightradar/` et `gui/`. L’application Flutter se trouve dans `flutter_app/`. Aucun code Streamlit/Pandas/Plotly n’est inclus : le README précédent annonçait des fonctions absentes. Il est conservé dans [la documentation historique](docs/README-python-original.md).

## Vérifications

```sh
cd flutter_app
flutter analyze
flutter test
flutter build web --web-renderer html --release
```

Depuis la racine, pour les modèles et le client Python (sans réseau) :

```sh
python -m unittest discover -s flightradar/tests -v
```

Les 11 tests Flutter et les 10 tests Python passent localement. Le workflow GitHub Actions est préparé dans `.github/workflows/checks.yml` ; il n’a pas été exécuté sur GitHub.

Les tests Flutter couvrent le parsing, les unités, les filtres, les coordonnées invalides, les doublons, les réponses HTTP et les parcours recherche/détail à 320, 390 et 1280 pixels.

## Client Python préexistant

```sh
python -m venv .venv
# activer cet environnement selon le système
pip install -r requirements.txt
# configurer GOOGLE_MAPS_API_KEY avec votre propre clé autorisée
python -m gui.main
```

Le client Python utilise PyQt5, QtWebEngine et Google Maps. Les délais réseau, l’encodage de recherche, la lecture des limites de carte, le chargement des logos et le passage des résultats réseau vers l’interface ont été revus. Les positions sont reçues périodiquement, puis extrapolées entre deux observations dans ce client historique. Son démarrage GUI et ses sources réseau externes n’ont pas été validés ici.

## Périmètre et contribution

Voir [la chronologie et le périmètre](docs/PROJECT_SCOPE.md) pour distinguer le contexte de stage, le code préexistant et les ajouts actuels. Le code Python préexistant mentionne Alexandr Bagirov dans son aide de lancement ; ces crédits sont conservés. La reprise actuelle Flutter est réalisée pour le portfolio de Hamza Kiry.

Projet pédagogique : ni outil de navigation aérienne, ni système officiel de l’aéroport. Historique analytique, IA prédictive et intégration SAP ne font pas partie de cette version.
