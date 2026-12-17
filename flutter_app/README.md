# Application Flutter / Dart — suivi des vols à Nador

Voir le [README principal](../README.md) pour lancer la démonstration, consulter les captures et les limites.

```sh
flutter pub get
flutter test
flutter build web --web-renderer html --release --pwa-strategy none
cd ..
python serve.py
```

Android : Java 17 et SDK Android 33 pour la version Flutter 3.13.2 utilisée ici.
Un APK debug a été compilé, mais aucun essai sur téléphone physique n’a été réalisé.

Cette version est une reprise actuelle après un stage d’un mois en août 2024. Le mode principal utilise OpenSky. Le mode Démo est signalé et utilise des vols fictifs. Le fond OpenStreetMap nécessite Internet.
