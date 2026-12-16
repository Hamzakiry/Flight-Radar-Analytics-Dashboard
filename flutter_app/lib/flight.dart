class Flight {
  final String id, number, airline, origin, destination, status, aircraft;
  final double? latitude, longitude, altitudeFt, speedKt;
  final DateTime observedAt;
  final String? country;
  final double? heading;
  final bool live;
  const Flight(
      {this.country,
      this.heading,
      this.live = false,
      required this.id,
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

  factory Flight.fromOpenSky(List<dynamic> row) {
    if (row.length < 17 || row[0] is! String || row[4] is! num) {
      throw const FormatException('État OpenSky incomplet');
    }
    double? value(int index, double min, double max) {
      final v = row[index];
      return v is num && v.isFinite && v >= min && v <= max
          ? v.toDouble()
          : null;
    }

    final altitude = value(7, -1000, 30000);
    final speed = value(9, 0, 1500);
    final callsign = row[1] is String ? (row[1] as String).trim() : null;
    final positionTime = row[3] is num ? row[3] as num : row[4] as num;
    return Flight(
        id: row[0],
        number: callsign == null || callsign.isEmpty
            ? row[0].toString().toUpperCase()
            : callsign,
        airline: 'Non fournie',
        origin: 'Non fourni',
        destination: 'Non fournie',
        status: row[8] == true ? 'Au sol' : 'En vol',
        aircraft: 'Non fourni',
        latitude: value(6, -90, 90),
        longitude: value(5, -180, 180),
        altitudeFt: altitude == null ? null : altitude * 3.280839895,
        speedKt: speed == null ? null : speed * 1.943844492,
        heading: value(10, 0, 360),
        country: row[2] is String ? row[2] : null,
        observedAt: DateTime.fromMillisecondsSinceEpoch(
            (positionTime * 1000).round(),
            isUtc: true),
        live: true);
  }

  bool get hasPosition => latitude != null && longitude != null;
  bool matches(String query, String filter) =>
      '$id $number ${country ?? ''} $airline $origin $destination'
          .toLowerCase()
          .contains(query.trim().toLowerCase()) &&
      (filter == 'Tous' || status == filter);
}
