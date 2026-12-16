# Suivi des vols — Nador El Aroui

Petit projet pédagogique : afficher des vols sur une carte, consulter une liste, rechercher un vol et ouvrir sa fiche.

**Contexte déclaré par Hamza Kiry : stage d’un mois en 2023.** Cette nouvelle version Flutter/Dart a été réalisée après le stage, en décembre 2026. Les captures montrent cette reprise actuelle et ne sont pas des captures historiques du stage.

## Fonctions

- Carte centrée sur Nador El Aroui, avec des repères d’avions.
- Liste des vols et recherche par numéro, compagnie ou aéroport.
- Fiche simple : compagnie, trajet, appareil, altitude et vitesse.
- Présentation adaptée au téléphone et à l’ordinateur.

La démonstration utilise cinq vols fictifs embarqués en JSON. Le fond OpenStreetMap nécessite Internet ; la liste, la recherche et les fiches restent utilisables sans service de vols. Il n’y a pas de connexion à un fournisseur de vols dans cette version Flutter.

## Lancer

Flutter 3.13.2 / Dart 3.1.0 ont été utilisés ici.

```sh
cd flutter_app
flutter pub get
flutter run -d chrome --web-renderer html
```

Sous Windows : double-cliquer sur `start-flutter.cmd`. Pour Android : brancher un appareil autorisé, puis lancer `flutter run -d <identifiant>` depuis `flutter_app`. Un APK de débogage est compilé avec Java 17 ; l’exécution sur un téléphone physique reste à vérifier.

## Captures réelles de la reprise Flutter

![Carte et liste de vols fictifs sur ordinateur](docs/screenshots/flutter-desktop-map.png)

![Application Flutter sur téléphone](docs/screenshots/flutter-mobile.png)

## Structure

```text
flutter_app/
  assets/demo_flights.json   # données fictives
  lib/flight.dart           # modèle et validation
  lib/repository.dart       # lecture du fichier
  lib/main.dart             # carte, recherche, liste et fiche
  test/                     # vérifications
flightradar/                # client Python préexistant
gui/                       # interface Python/PyQt5 préexistante
```

## Vérifications

```sh
cd flutter_app
flutter analyze
flutter test
flutter build web --web-renderer html --release
```

Depuis la racine : `python -m unittest discover -s flightradar/tests -v`.
Les 9 tests Flutter et les 10 tests Python passent localement. Les tests Flutter couvrent les données, la recherche et la fiche aux largeurs 320, 390 et 1280 pixels. Les tests Python du client préexistant sont indépendants du réseau. Un workflow de vérification est préparé, mais n’a pas été exécuté sur GitHub.

## Version Python conservée

Le dépôt préexistant contient une application Python/PyQt5, pas un tableau de bord Streamlit. Son README d’origine est conservé dans `docs/README-python-original.md`. Les appels réseau, la recherche, la carte et les tâches de l’interface Python ont reçu des corrections ; son exécution GUI et son accès aux données externes n’ont pas été validés ici.

```sh
python -m venv .venv
# activer l’environnement
pip install -r requirements.txt
# configurer GOOGLE_MAPS_API_KEY
python -m gui.main
```

Les crédits préexistants, dont Alexandr Bagirov dans l’aide du client Python, sont conservés. Voir [le périmètre et la chronologie](docs/PROJECT_SCOPE.md).

Ce projet n’est pas présenté comme un système officiel utilisé par l’aéroport.
