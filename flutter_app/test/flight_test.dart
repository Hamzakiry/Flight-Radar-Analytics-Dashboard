import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nador_flight_monitor/flight.dart';
import 'package:nador_flight_monitor/repository.dart';

void main() {
  final raw = File('assets/demo_flights.json')
      .readAsStringSync()
      .replaceFirst('\uFEFF', '');
  Map<String, dynamic> sample() =>
      Map<String, dynamic>.from(jsonDecode(raw)['flights'][0]);
  test('demo contains Nador arrivals and departures', () {
    final flights = FlightRepository.decode(raw);
    expect(flights.length, 5);
    expect(flights.any((f) => f.destination == 'NDR'), isTrue);
    expect(flights.any((f) => f.origin == 'NDR'), isTrue);
  });
  test('search combines route, flight and status', () {
    final f = Flight.fromJson(sample());
    expect(f.matches(' ndr ', 'Arrivée'), isTrue);
    expect(f.matches('demo101', 'Tous'), isTrue);
    expect(f.matches('NDR', 'Départ'), isFalse);
    expect(f.matches('unknown', 'Tous'), isFalse);
  });
  test('invalid coordinates are rejected', () {
    expect(() => Flight.fromJson(sample()..['latitude'] = 120),
        throwsFormatException);
  });
  test('negative altitude and unknown status are rejected', () {
    expect(() => Flight.fromJson(sample()..['altitudeFt'] = -1),
        throwsFormatException);
    expect(() => Flight.fromJson(sample()..['status'] = 'Inventé'),
        throwsFormatException);
  });
  test('timestamps require a timezone', () {
    expect(
        () => Flight.fromJson(sample()..['observedAt'] = '2026-12-16T10:00:00'),
        throwsFormatException);
  });
  test('malformed payload and duplicate IDs are rejected', () {
    expect(() => FlightRepository.decode('{}'), throwsFormatException);
    expect(
        () => FlightRepository.decode(jsonEncode({
              'flights': [sample(), sample()]
            })),
        throwsFormatException);
  });
  test('HTTP data is decoded with explicit units', () async {
    final repo = FlightRepository(
        client: MockClient((_) async => http.Response(raw, 200,
            headers: {'content-type': 'application/json; charset=utf-8'})));
    final flights =
        await repo.load(demo: false, endpoint: 'https://example.test/flights');
    expect(flights.first.speedKt, 320);
    expect(flights.first.observedAt.isUtc, isTrue);
    repo.close();
  });
  test('HTTP failure surfaces without substituting demo data', () async {
    final repo = FlightRepository(
        client: MockClient((_) async => http.Response('', 503)));
    await expectLater(
        repo.load(demo: false, endpoint: 'https://example.test/flights'),
        throwsException);
    repo.close();
  });
}
