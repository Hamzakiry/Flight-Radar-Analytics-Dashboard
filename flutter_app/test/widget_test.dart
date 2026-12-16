import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nador_flight_monitor/main.dart';
import 'package:nador_flight_monitor/flight.dart';
import 'package:nador_flight_monitor/repository.dart';
import 'dart:io';

class FixtureRepository extends FlightRepository {
  @override
  Future<List<Flight>> load({bool demo = false}) async =>
      FlightRepository.decode(
          File('assets/demo_flights.json').readAsStringSync());
}

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('search and details at width $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(FlightApp(
          repository: FixtureRepository(), mapTiles: false, initialDemo: true));
      await tester.pumpAndSettle();
      expect(find.text('Démonstration - données fictives'), findsOneWidget);
      expect(find.text('5 vol(s) affiché(s)'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'DEMO101');
      await tester.pumpAndSettle();
      expect(find.text('1 vol(s) affiché(s)'), findsOneWidget);
      final row = find.widgetWithText(ListTile, 'DEMO101');
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Détail du vol DEMO101'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'inexistant');
      await tester.pumpAndSettle();
      expect(find.text('0 vol(s) affiché(s)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
