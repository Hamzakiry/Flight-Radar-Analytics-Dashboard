class Flight {
  final String id, number, airline, origin, destination, status, aircraft;
  final double latitude, longitude, altitudeFt, speedKt;
  final DateTime observedAt;
  const Flight(
      {required this.id,
      required this.number,
      required this.airline,
      required this.origin,
      required this.destination,
      required this.status,
      required this.aircraft,
      required this.latitude,
      required this.longitude,
      required this.altitudeFt,
      required this.speedKt,
      required this.observedAt});
  factory Flight.fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Champ manquant : $key');
      }
      return value.trim();
    }

    double number(String key, double min, double max) {
      final value = json[key];
      if (value is! num || !value.isFinite || value < min || value > max) {
        throw FormatException('Valeur invalide : $key');
      }
      return value.toDouble();
    }

    final timestamp = DateTime.tryParse(text('observedAt'));
    if (timestamp == null ||
        !RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(json['observedAt'])) {
      throw const FormatException('Fuseau horaire requis');
    }
    final status = text('status');
    if (!['Arrivée', 'Départ', 'En vol'].contains(status)) {
      throw const FormatException('Statut inconnu');
    }
    return Flight(
        id: text('id'),
        number: text('number'),
        airline: text('airline'),
        origin: text('origin'),
        destination: text('destination'),
        status: status,
        aircraft: text('aircraft'),
        latitude: number('latitude', -90, 90),
        longitude: number('longitude', -180, 180),
        altitudeFt: number('altitudeFt', 0, 65000),
        speedKt: number('speedKt', 0, 1500),
        observedAt: timestamp.toUtc());
  }
  bool matches(String query, String filter) =>
      '$number $airline $origin $destination'
          .toLowerCase()
          .contains(query.trim().toLowerCase()) &&
      (filter == 'Tous' || status == filter);
}
