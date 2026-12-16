# Service de vols optionnel

La démonstration n'appelle aucun service de vols externe. Pour utiliser une source autorisée,
fournir à la compilation `--dart-define=FLIGHTS_API_URL=https://votre-service/flights`.
Cette adresse est publique dans le binaire : ne pas y inclure de clé privée.
Le bouton « Utiliser le service » apparaît seulement si cette variable est définie.

Le service doit retourner HTTP 200 et un objet JSON de la forme du fichier
`flutter_app/assets/demo_flights.json` :

```json
{"flights":[{"id":"unique-id","number":"VOL123","airline":"Compagnie",
"origin":"ORY","destination":"NDR","status":"Arrivée","aircraft":"A320",
"latitude":35.5,"longitude":-3.1,"altitudeFt":18000,"speedKt":320,
"observedAt":"2026-12-16T10:00:00Z"}]}
```

- Statuts acceptés : `Arrivée`, `Départ`, `En vol`. « Arrivée » signifie un vol à destination
  de Nador, pas une confirmation d'atterrissage. Le backend doit faire ce classement.
- Coordonnées WGS84 ; altitude en pieds ; vitesse sol en nœuds ; horodatage avec fuseau.
- Identifiants uniques ; champs requis ; listes vides acceptées.
- Délai réseau de 10 secondes, rafraîchissement toutes les 30 secondes ; dernière réponse
  conservée et message d'erreur si la récupération échoue. Aucun remplacement silencieux
  des données du service par les données fictives.
- Sur le web, le backend doit autoriser l'origine locale par CORS.
- Le client ne possède pas de connecteur FlightRadar24 opérationnel validé pour Flutter.
  Le client Python historique utilise une source non officielle dont la disponibilité n'est pas garantie.
