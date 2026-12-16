import 'dart:convert';
import 'package:flutter/services.dart';
import 'flight.dart';

class FlightRepository {
  Future<List<Flight>> load() async =>
      decode(await rootBundle.loadString('assets/demo_flights.json'));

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
