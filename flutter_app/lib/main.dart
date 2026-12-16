import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'flight.dart';
import 'repository.dart';

void main() => runApp(const FlightApp());
const nador = LatLng(34.9888, -3.0282);

class FlightApp extends StatelessWidget {
  final FlightRepository? repository;
  final bool mapTiles;
  const FlightApp({super.key, this.repository, this.mapTiles = true});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Suivi des vols - Nador',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: false,
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: const Color(0xfff4f5f7),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xff174d7b))),
      home: FlightHome(repository: repository, mapTiles: mapTiles));
}

class FlightHome extends StatefulWidget {
  final FlightRepository? repository;
  final bool mapTiles;
  const FlightHome({super.key, this.repository, this.mapTiles = true});
  @override
  State<FlightHome> createState() => _FlightHomeState();
}

class _FlightHomeState extends State<FlightHome> {
  List<Flight> flights = [];
  Flight? selected;
  String query = '';
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await (widget.repository ?? FlightRepository()).load();
      if (!mounted) return;
      setState(() {
        flights = data;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'Impossible de charger la liste des vols.';
        loading = false;
      });
    }
  }

  void select(Flight flight) => setState(() => selected = flight);

  @override
  Widget build(BuildContext context) {
    final visible = flights.where((f) => f.matches(query, 'Tous')).toList();
    return Scaffold(
        appBar: AppBar(title: const Text('Suivi des vols')),
        body: SafeArea(child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 900;
          return SingleChildScrollView(
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text('Aéroport Nador El Aroui',
                                    style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold)),
                                const SizedBox(height: 8),
                                const Text('Démonstration - données fictives',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.black54)),
                                const SizedBox(height: 16),
                                TextField(
                                    onChanged: (value) => setState(() {
                                          query = value;
                                          selected = null;
                                        }),
                                    decoration: const InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(),
                                        prefixIcon: Icon(Icons.search),
                                        labelText:
                                            'Vol, compagnie ou aéroport')),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(
                                        '${visible.length} vol(s) affiché(s)')),
                                if (loading) const LinearProgressIndicator(),
                                if (error != null)
                                  Card(
                                      child: ListTile(
                                          title: Text(error!),
                                          trailing: TextButton(
                                              onPressed: load,
                                              child: const Text('Réessayer')))),
                                if (wide)
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                            flex: 3,
                                            child: mapPanel(visible, 380)),
                                        const SizedBox(width: 16),
                                        Expanded(
                                            flex: 2,
                                            child: flightList(visible)),
                                      ])
                                else ...[
                                  mapPanel(visible, 260),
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
                                        'Projet pédagogique • Hamza Kiry\nReprise actuelle d’un projet de stage. Les vols de cette démonstration ne sont pas réels.',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.black54))),
                              ])))));
        })));
  }

  Widget mapPanel(List<Flight> visible, double height) => Card(
      margin: EdgeInsets.zero,
      child: Column(children: [
        const Padding(
            padding: EdgeInsets.all(12),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Carte des vols',
                    style: TextStyle(fontWeight: FontWeight.bold)))),
        SizedBox(
            height: height,
            child: FlutterMap(
                options: const MapOptions(initialCenter: nador, initialZoom: 7),
                children: [
                  if (widget.mapTiles)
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
                                    ? Colors.orange.shade800
                                    : Colors.blue.shade800))))
                  ]),
                  const Align(
                      alignment: Alignment.bottomRight,
                      child: ColoredBox(
                          color: Colors.white,
                          child: Padding(
                              padding: EdgeInsets.all(3),
                              child: Text('© OpenStreetMap contributors',
                                  style: TextStyle(fontSize: 10))))),
                ])),
        const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Connexion Internet nécessaire pour le fond de carte.',
                style: TextStyle(fontSize: 11, color: Colors.black54))),
      ]));

  Widget flightList(List<Flight> visible) => Card(
      margin: EdgeInsets.zero,
      child: visible.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24), child: Text('Aucun vol trouvé.'))
          : Column(
              children: visible
                  .map((f) => ListTile(
                      selected: selected?.id == f.id,
                      selectedTileColor: const Color(0xffe4eff9),
                      leading: Icon(Icons.flight, color: Colors.blue.shade800),
                      title: Text(f.number,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${f.origin} → ${f.destination}'),
                      trailing: const Icon(Icons.chevron_right),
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
                  tooltip: 'Fermer',
                  onPressed: () => setState(() => selected = null),
                  icon: const Icon(Icons.close))
            ]),
            Wrap(spacing: 28, runSpacing: 12, children: [
              field('Compagnie', f.airline),
              field('Trajet', '${f.origin} → ${f.destination}'),
              field('Appareil', f.aircraft),
              field('Altitude', '${f.altitudeFt.round()} ft'),
              field('Vitesse', '${f.speedKt.round()} kt'),
            ]),
          ])));
  Widget field(String title, String value) => SizedBox(
      width: 160,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 3),
        Text(value)
      ]));
}
