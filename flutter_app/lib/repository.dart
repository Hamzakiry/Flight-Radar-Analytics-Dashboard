import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'flight.dart';

class FlightRepository {
  final http.Client client;
  DateTime? snapshotTime;
  FlightRepository({http.Client? client}) : client = client ?? http.Client();

  Future<List<Flight>> load({bool demo = false}) async {
    if (demo) {
      snapshotTime = null;
      return decode(await rootBundle.loadString('assets/demo_flights.json'));
    }
    final endpoint = kIsWeb
        ? Uri.base.resolve('/api/states')
        : Uri.parse('https://opensky-network.org/api/states/all');
    final response =
        await client.get(endpoint).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception(response.statusCode == 429
          ? 'Quota OpenSky atteint.'
          : 'Source OpenSky indisponible.');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic> ||
        data['time'] is! num ||
        (data['states'] != null && data['states'] is! List)) {
      throw const FormatException('Réponse OpenSky invalide');
    }
    final flights = decodeStates(data);
    snapshotTime = DateTime.fromMillisecondsSinceEpoch(
        ((data['time'] as num) * 1000).round(),
        isUtc: true);
    return flights;
  }

  static List<Flight> decodeStates(Map<String, dynamic> data) {
    final flights = <Flight>[];
    final ids = <String>{};
    for (final row in data['states'] as List? ?? []) {
      if (row is! List) continue;
      try {
        final flight = Flight.fromOpenSky(row);
        if (ids.add(flight.id)) flights.add(flight);
      } on FormatException {
        continue;
      }
    }
    // Keep the airport project easy to demonstrate without dropping global data.
    double distance(Flight f) => f.hasPosition
        ? (f.latitude! - 34.9888) * (f.latitude! - 34.9888) +
            (f.longitude! + 3.0282) * (f.longitude! + 3.0282)
        : double.infinity;
    flights.sort((a, b) => distance(a).compareTo(distance(b)));
    return flights;
  }

  void close() => client.close();

  static List<Flight> decode(String raw) {
    final json = jsonDecode(raw.replaceFirst('\uFEFF', ''));
    if (json is! Map || json['flights'] is! List) {
      throw const FormatException('Liste de vols invalide');
    }
    final seen = <String>{};
    return (json['flights'] as List).map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Vol invalide');
      }
      final flight = Flight.fromJson(item);
      if (!seen.add(flight.id)) {
        throw const FormatException('Identifiant dupliqué');
      }
      return flight;
    }).toList();
  }
}
