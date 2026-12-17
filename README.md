# Suivi des vols — Nador El Aroui

Petit projet pédagogique : afficher des vols sur une carte, consulter une liste, rechercher un vol et ouvrir sa fiche.

**Contexte déclaré par Hamza Kiry : stage d’un mois en août 2024.** Cette nouvelle version Flutter/Dart a été réalisée après le stage, en décembre 2026. Les captures montrent cette reprise actuelle et ne sont pas des captures historiques du stage.

## Fonctions

- Carte centrée sur Nador El Aroui, avec des repères d’avions.
- Liste des vols et recherche par numéro, compagnie ou aéroport.
- Fiche simple : compagnie, trajet, appareil, altitude et vitesse.
- Présentation adaptée au téléphone et à l’ordinateur.

Le mode principal charge les observations actuelles de l’API publique [OpenSky](https://openskynetwork.github.io/opensky-api/rest.html), via `/states/all` sans restriction géographique. Tous les états valides reçus sont conservés dans la liste, y compris ceux sans position. Seuls les appareils avec coordonnées peuvent apparaître sur la carte. Un bouton permet de voir le monde ou de revenir à Nador. En vue mondiale, les appareils sont représentés par des points pour garder la carte lisible ; en zoomant, les avions individuels réapparaissent. La liste est virtualisée pour éviter de créer des milliers de lignes en même temps.

Le réseau OpenSky n’est pas exhaustif : « tous les appareils reçus » ne signifie pas tous les vols du monde. Il fournit indicatif, adresse ICAO24, pays associé à cette adresse, coordonnées, altitude, vitesse, cap et date d’observation. Il ne fournit pas les compagnies, les trajets commerciaux ni le modèle d’appareil via cet endpoint. Ces valeurs ne sont pas inventées.

Le bouton **Actualiser** récupère un instantané. Le petit serveur local partage un cache de 60 secondes afin de limiter les appels. L’accès anonyme est soumis à des quotas ; un message d’erreur s’affiche si le service ne répond plus. Aucun basculement silencieux vers les données fictives n’est effectué. Les anciennes données restent datées jusqu’à une actualisation réussie.

Le bouton **Démo** charge explicitement cinq vols fictifs embarqués en JSON. Le fond OpenStreetMap nécessite Internet dans les deux modes. Les appareils au sol sont distingués ; les informations de vol inconnues restent indisponibles.

## Lancer

Flutter 3.13.2 / Dart 3.1.0 ont été utilisés ici.

```sh
cd flutter_app
flutter pub get
flutter build web --web-renderer html --release --pwa-strategy none
cd ..
python serve.py
```

Ouvrir ensuite http://127.0.0.1:8766/. Sous Windows : double-cliquer sur `start-flutter.cmd`. Le serveur Python local sert uniquement les fichiers web et relaie OpenSky ; sur Android, le client Dart appelle OpenSky directement en HTTPS. Pour Android : brancher un appareil autorisé, puis lancer `flutter run -d <identifiant>` depuis `flutter_app`. Un APK de débogage est compilé avec Java 17 ; l’exécution sur un téléphone physique reste à vérifier.

## Captures réelles de la reprise Flutter

Captures du mode direct : la date de l’instantané OpenSky est visible. La source utilisée est toujours indiquée dans l’interface.

![Carte et liste des observations OpenSky sur ordinateur](docs/screenshots/flutter-live-detail.png)

![Application Flutter sur téléphone](docs/screenshots/flutter-live-mobile.png)

## Structure

```text
flutter_app/
  assets/demo_flights.json   # données fictives
  lib/flight.dart           # modèle et validation
  lib/repository.dart       # API OpenSky / démo explicite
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
Les 15 tests Flutter et les 13 tests Python passent localement. Les tests Flutter couvrent les données OpenSky, les conversions d’unités, les coordonnées manquantes, les quotas, la recherche et la fiche aux largeurs 320, 390 et 1280 pixels. Les tests Python du client préexistant sont indépendants du réseau. Le workflow GitHub Actions a également validé les tests Python, les tests Flutter et la compilation web.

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
