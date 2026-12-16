import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nador_flight_monitor/flight.dart';
import 'package:nador_flight_monitor/repository.dart';

List<dynamic> state({bool position = true, bool ground = false}) => [
  'abc123', 'TEST01  ', 'Morocco', 1797448800, 1797448805,
  position ? -3.1 : null, position ? 35.1 : null, 3048, ground, 100,
  90, 0, null, 3100, null, false, 0,
];

void main() {
  test('OpenSky units and identity are preserved without invented route', () {
    final f = Flight.fromOpenSky(state());
    expect(f.number, 'TEST01');
    expect(f.altitudeFt!, closeTo(10000, .01));
    expect(f.speedKt!, closeTo(194.3844, .01));
    expect(f.live, isTrue);
    expect(f.origin, 'Non fourni');
    expect(f.matches('abc123', 'Tous'), isTrue);
  });
  test('no position remains in the list but cannot make a map marker', () {
    final f = Flight.fromOpenSky(state(position: false));
    expect(f.hasPosition, isFalse);
    expect(f.latitude, isNull);
  });
  test('ground status is not labelled as an arrival', () {
    expect(Flight.fromOpenSky(state(ground: true)).status, 'Au sol');
  });
  test('all valid states are kept, duplicates and malformed rows ignored', () {
    final states = List.generate(1000, (i) => state()..[0] = 'id$i');
    final result = FlightRepository.decodeStates({'states': [...states, states.first, []]});
    expect(result.length, 1000);
  });
  test('live HTTP loads the source timestamp', () async {
    final repo = FlightRepository(client: MockClient((_) async => http.Response(
      jsonEncode({'time': 1797448805, 'states': [state()]}), 200)));
    expect((await repo.load()).length, 1);
    expect(repo.snapshotTime!.isUtc, isTrue);
    repo.close();
  });
  test('quota failure never falls back to demo', () async {
    final repo = FlightRepository(client: MockClient((_) async => http.Response('', 429)));
    await expectLater(repo.load(), throwsException);
    expect(repo.snapshotTime, isNull);
    repo.close();
  });
}
