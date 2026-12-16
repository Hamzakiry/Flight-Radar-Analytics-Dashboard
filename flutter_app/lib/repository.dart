import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'flight.dart';

class FlightRepository {
  final http.Client client;
  FlightRepository({http.Client? client}) : client = client ?? http.Client();
  Future<List<Flight>> load({bool demo = true, String endpoint = ''}) async {
    final String raw;
    if (demo) {
      raw = await rootBundle.loadString('assets/demo_flights.json');
    } else {
      final uri = Uri.tryParse(endpoint);
      if (uri == null ||
          !uri.hasAuthority ||
          !['http', 'https'].contains(uri.scheme)) {
        throw const FormatException('Service non configuré');
      }
      final response =
          await client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw Exception('Service indisponible (${response.statusCode})');
      }
      raw = utf8.decode(response.bodyBytes);
    }
    return decode(raw);
  }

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

  void close() => client.close();
}
