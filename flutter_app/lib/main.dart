import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'flight.dart';
import 'repository.dart';

void main() => runApp(const FlightApp());
const nador = LatLng(34.9888, -3.0282);
const apiUrl = String.fromEnvironment('FLIGHTS_API_URL');

class FlightApp extends StatelessWidget {
  final FlightRepository? repository;
  const FlightApp({super.key, this.repository});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Suivi des vols - Nador',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: false,
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: const Color(0xfff4f5f7),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xff174d7b))),
      home: FlightHome(repository: repository));
}

class FlightHome extends StatefulWidget {
  final FlightRepository? repository;
  const FlightHome({super.key, this.repository});
  @override
  State<FlightHome> createState() => _FlightHomeState();
}

class _FlightHomeState extends State<FlightHome> {
  late final FlightRepository repository;
  List<Flight> flights = [];
  String query = '', filter = 'Tous';
  bool loading = true, demo = true, onlineMap = false;
  String? error;
  Flight? selected;
  DateTime? loadedAt;
  Timer? refreshTimer;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    repository = widget.repository ?? FlightRepository();
    load();
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    repository.close();
    super.dispose();
  }

  Future<void> load() async {
    final request = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await repository.load(demo: demo, endpoint: apiUrl);
      if (!mounted || request != generation) return;
      setState(() {
        flights = result;
        loadedAt = DateTime.now();
        loading = false;
        if (selected != null) {
          final matches = result.where((f) => f.id == selected!.id);
          selected = matches.isEmpty ? null : matches.first;
        }
      });
    } catch (_) {
      if (!mounted || request != generation) return;
      setState(() {
        loading = false;
        error =
            'Impossible de charger les vols. Vérifiez le service puis réessayez.';
      });
    }
  }

  void changeSource() {
    refreshTimer?.cancel();
    setState(() {
      demo = !demo;
      flights = [];
      selected = null;
      loadedAt = null;
    });
    load();
    if (!demo) {
      refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!loading) load();
      });
    }
  }

  String time(DateTime d) =>
      '${d.toUtc().hour.toString().padLeft(2, '0')}:${d.toUtc().minute.toString().padLeft(2, '0')} UTC';
  @override
  Widget build(BuildContext context) {
    final visible = flights.where((f) => f.matches(query, filter)).toList();
    return Scaffold(
        appBar: AppBar(title: const Text('Suivi des vols'), actions: [
          IconButton(
              tooltip: 'Actualiser',
              onPressed: loading ? null : load,
              icon: const Icon(Icons.refresh))
        ]),
        body: SafeArea(child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 900;
          return SingleChildScrollView(
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text('Aéroport Nador El Aroui',
                                    style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                const Text(
                                    'Consultation des vols et de leurs positions',
                                    style: TextStyle(color: Colors.black54)),
                                const SizedBox(height: 12),
                                Wrap(
                                    spacing: 12,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Chip(
                                          backgroundColor: demo
                                              ? const Color(0xffffedcc)
                                              : const Color(0xffdbf0df),
                                          label: Text(demo
                                              ? 'Démonstration - données fictives'
                                              : 'Service externe')),
                                      if (apiUrl.isNotEmpty)
                                        OutlinedButton(
                                            onPressed: changeSource,
                                            child: Text(demo
                                                ? 'Utiliser le service'
                                                : 'Mode démonstration')),
                                      Text(
                                          loadedAt == null
                                              ? 'Chargement…'
                                              : 'Chargé à ${time(loadedAt!)}',
                                          style: const TextStyle(fontSize: 12)),
                                    ]),
                                if (demo)
                                  const Text(
                                      'Scénario fixe de présentation : aucune position en temps réel.',
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.black54)),
                                if (loading)
                                  const LinearProgressIndicator(minHeight: 2),
                                if (error != null)
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: Material(
                                          color: const Color(0xffffe8e7),
                                          child: ListTile(
                                              title: Text(error!),
                                              trailing: TextButton(
                                                  onPressed:
                                                      loading ? null : load,
                                                  child: const Text(
                                                      'Réessayer'))))),
                                const SizedBox(height: 16),
                                TextField(
                                    onChanged: (v) => setState(() => query = v),
                                    decoration: const InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(Icons.search),
                                        labelText:
                                            'Vol, compagnie ou aéroport')),
                                const SizedBox(height: 8),
                                Wrap(
                                    spacing: 8,
                                    children:
                                        ['Tous', 'Arrivée', 'Départ', 'En vol']
                                            .map((v) => ChoiceChip(
                                                label: Text(v),
                                                selected: filter == v,
                                                onSelected: (_) => setState(() {
                                                      filter = v;
                                                      selected = null;
                                                    })))
                                            .toList()),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Text(
                                        '${visible.length} vol(s) affiché(s)',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                if (wide)
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                            flex: 3,
                                            child: mapPanel(visible, 400)),
                                        const SizedBox(width: 16),
                                        Expanded(
                                            flex: 2, child: flightList(visible))
                                      ])
                                else ...[
                                  mapPanel(visible, 270),
                                  const SizedBox(height: 16),
                                  flightList(visible)
                                ],
                                if (selected != null) ...[
                                  const SizedBox(height: 16),
                                  details(selected!)
                                ],
                                const Padding(
                                    padding: EdgeInsets.only(top: 20),
                                    child: Text(
                                        'Projet pédagogique • Hamza Kiry\nVersion Flutter améliorée après le stage. Ne pas utiliser pour la navigation aérienne.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54))),
                              ])))));
        })));
  }

  void select(Flight f) => setState(() => selected = f);
  Widget mapPanel(List<Flight> visible, double height) => Card(
      margin: EdgeInsets.zero,
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              const Expanded(
                  child: Text('Positions des vols',
                      style: TextStyle(fontWeight: FontWeight.bold))),
              const Text('Fond en ligne', style: TextStyle(fontSize: 12)),
              Switch(
                  value: onlineMap,
                  onChanged: (v) => setState(() => onlineMap = v))
            ])),
        SizedBox(
            height: height,
            child: onlineMap
                ? FlutterMap(
                    options:
                        const MapOptions(initialCenter: nador, initialZoom: 7),
                    children: [
                        TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName:
                                'com.hamzakiry.nador_flight_monitor'),
                        MarkerLayer(markers: [
                          const Marker(
                              point: nador,
                              width: 30,
                              height: 30,
                              child: Icon(Icons.local_airport)),
                          ...visible.map((f) => Marker(
                              point: LatLng(f.latitude, f.longitude),
                              width: 44,
                              height: 44,
                              child: IconButton(
                                  tooltip: f.number,
                                  onPressed: () => select(f),
                                  icon: Icon(Icons.flight,
                                      color: selected?.id == f.id
                                          ? Colors.orange
                                          : Colors.blue.shade800))))
                        ]),
                        const Align(
                            alignment: Alignment.bottomRight,
                            child: ColoredBox(
                                color: Colors.white,
                                child: Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Text('© OpenStreetMap contributors',
                                        style: TextStyle(fontSize: 10))))),
                      ])
                : LayoutBuilder(
                    builder: (context, box) => Stack(children: [
                          Positioned.fill(
                              child: CustomPaint(painter: PositionGrid())),
                          const Positioned(
                              left: 8,
                              top: 8,
                              child: Text(
                                  'Vue géographique simplifiée • hors ligne',
                                  style: TextStyle(fontSize: 10))),
                          ...visible.map((f) => Positioned(
                              left: ((f.longitude + 6) / 6).clamp(.02, .92) *
                                  (box.maxWidth - 44),
                              top: ((37 - f.latitude) / 4).clamp(.1, .8) *
                                  (box.maxHeight - 44),
                              child: Column(children: [
                                IconButton(
                                    tooltip: f.number,
                                    onPressed: () => select(f),
                                    icon: Icon(Icons.flight,
                                        color: selected?.id == f.id
                                            ? Colors.orange.shade800
                                            : Colors.blue.shade800)),
                                Text(f.number,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        backgroundColor: Colors.white))
                              ]))),
                          Positioned(
                              left: (box.maxWidth - 44) * .4953,
                              top: (box.maxHeight - 44) * .503,
                              child: const Column(children: [
                                Icon(Icons.local_airport, size: 22),
                                Text('Nador', style: TextStyle(fontSize: 10))
                              ])),
                        ]))),
        const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
                'Positions observées. Le fond OpenStreetMap nécessite Internet.',
                style: TextStyle(fontSize: 11, color: Colors.black54))),
      ]));
  Widget flightList(List<Flight> visible) => visible.isEmpty
      ? Card(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(loading
                  ? 'Chargement…'
                  : 'Aucun vol ne correspond à votre recherche.')))
      : Card(
          margin: EdgeInsets.zero,
          child: Column(
              children: visible
                  .map((f) => ListTile(
                      selected: selected?.id == f.id,
                      selectedTileColor: const Color(0xffe4eff9),
                      isThreeLine: true,
                      leading: Icon(
                          f.status == 'Arrivée'
                              ? Icons.flight_land
                              : Icons.flight_takeoff,
                          color: Colors.blue.shade800),
                      title: Text(f.number,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle:
                          Text('${f.origin} → ${f.destination}\n${f.airline}'),
                      trailing:
                          Text(f.status, style: const TextStyle(fontSize: 11)),
                      onTap: () => select(f)))
                  .toList()));
  Widget details(Flight f) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text('Détail du vol ${f.number}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton(
                  tooltip: 'Fermer le détail',
                  onPressed: () => setState(() => selected = null),
                  icon: const Icon(Icons.close))
            ]),
            Wrap(spacing: 28, runSpacing: 12, children: [
              field('Compagnie', f.airline),
              field('Trajet', '${f.origin} → ${f.destination}'),
              field('Appareil', f.aircraft),
              field('Statut', f.status),
              field('Altitude', '${f.altitudeFt.round()} ft'),
              field('Vitesse sol', '${f.speedKt.round()} kt'),
              field('Latitude / longitude',
                  '${f.latitude.toStringAsFixed(4)}, ${f.longitude.toStringAsFixed(4)}'),
              field('Observation',
                  '${f.observedAt.toIso8601String().substring(0, 10)} ${time(f.observedAt)}')
            ]),
          ])));
  Widget field(String label, String value) => SizedBox(
      width: 180,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 3),
        Text(value)
      ]));
}

class PositionGrid extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xffedf3f6));
    final line = Paint()..color = const Color(0xffcbd7df);
    for (var i = 1; i < 6; i++) {
      canvas.drawLine(Offset(size.width * i / 6, 0),
          Offset(size.width * i / 6, size.height), line);
    }
    for (var i = 1; i < 4; i++) {
      canvas.drawLine(Offset(0, size.height * i / 4),
          Offset(size.width, size.height * i / 4), line);
    }
    final p = TextPainter(textDirection: TextDirection.ltr);
    for (var i = 0; i < 6; i++) {
      p.text = TextSpan(
          text: '${-6 + i}°',
          style: const TextStyle(fontSize: 10, color: Colors.blueGrey));
      p.layout();
      p.paint(canvas, Offset(size.width * i / 6 + 3, size.height - 14));
    }
  }

  @override
  bool shouldRepaint(covariant PositionGrid oldDelegate) => false;
}
