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
  final bool initialDemo;
  const FlightApp(
      {super.key,
      this.repository,
      this.mapTiles = true,
      this.initialDemo = false});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Suivi des vols - Nador',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          useMaterial3: false,
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: const Color(0xfff4f5f7),
          appBarTheme: const AppBarTheme(backgroundColor: Color(0xff174d7b))),
      home: FlightHome(
          repository: repository,
          mapTiles: mapTiles,
          initialDemo: initialDemo));
}

class FlightHome extends StatefulWidget {
  final FlightRepository? repository;
  final bool mapTiles;
  final bool initialDemo;
  const FlightHome(
      {super.key,
      this.repository,
      this.mapTiles = true,
      this.initialDemo = false});
  @override
  State<FlightHome> createState() => _FlightHomeState();
}

class _FlightHomeState extends State<FlightHome> {
  List<Flight> flights = [];
  Flight? selected;
  String query = '';
  bool loading = true;
  String? error;
  late final FlightRepository repository;
  final mapController = MapController();
  late bool demo;
  bool worldView = false;

  @override
  void initState() {
    super.initState();
    repository = widget.repository ?? FlightRepository();
    demo = widget.initialDemo;
    load();
  }

  @override
  void dispose() {
    repository.close();
    mapController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await repository.load(demo: demo);
      if (!mounted) return;
      setState(() {
        flights = data;
        if (selected != null) {
          final found = data.where((f) => f.id == selected!.id);
          selected = found.isEmpty ? null : found.first;
        }
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'Source indisponible ou quota atteint. Réessayez plus tard.';
        loading = false;
      });
    }
  }

  void select(Flight flight) => setState(() => selected = flight);

  @override
  Widget build(BuildContext context) {
    final visible = flights.where((f) => f.matches(query, 'Tous')).toList();
    return Scaffold(
        appBar: AppBar(title: const Text('Suivi des vols'), actions: [
          IconButton(
              tooltip: 'Actualiser',
              onPressed: loading ? null : load,
              icon: const Icon(Icons.refresh)),
          TextButton(
              onPressed: loading
                  ? null
                  : () {
                      setState(() {
                        demo = !demo;
                        flights = [];
                        selected = null;
                      });
                      load();
                    },
              child: Text(demo ? 'Direct' : 'Démo',
                  style: const TextStyle(color: Colors.white))),
        ]),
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
                                Text(
                                    demo
                                        ? 'Démonstration - données fictives'
                                        : 'Direct - observations OpenSky, couverture non exhaustive',
                                    style: const TextStyle(
                                        fontSize: 12, color: Colors.black54)),
                                if (!demo && repository.snapshotTime != null)
                                  Text(
                                      'Instantané : ${repository.snapshotTime!.toIso8601String().replaceFirst('T', ' ').split('.').first} UTC • cache 60 s',
                                      style: const TextStyle(
                                          fontSize: 11, color: Colors.black54)),
                                const SizedBox(height: 16),
                                TextField(
                                    onChanged: (value) => setState(() {
                                          query = value;
                                          selected = null;
                                        }),
                                    decoration: InputDecoration(
                                        isDense: true,
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: const OutlineInputBorder(),
                                        prefixIcon: const Icon(Icons.search),
                                        labelText: demo
                                            ? 'Vol, compagnie ou aéroport'
                                            : 'Indicatif, adresse ICAO24 ou pays')),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(
                                        '${visible.length} ${demo ? 'vol(s)' : 'appareil(s)'} affiché(s)')),
                                if (loading) const LinearProgressIndicator(),
                                if (error != null)
                                  Card(
                                      child: ListTile(
                                          title: Text(error!),
                                          trailing: TextButton(
                                              onPressed: loading ? null : load,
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
                                        'Projet pédagogique • Hamza Kiry\nOpenSky fournit les observations reçues par son réseau. Les trajets commerciaux et compagnies ne sont pas fournis. La démo utilise des vols fictifs.',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.black54))),
                              ])))));
        })));
  }

  Widget mapPanel(List<Flight> visible, double height) => Card(
      margin: EdgeInsets.zero,
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Row(children: [
                  const Expanded(
                      child: Text('Carte des vols',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  IconButton(
                      tooltip: 'Voir le monde',
                      onPressed: () =>
                          mapController.move(const LatLng(20, 0), 2),
                      icon: const Icon(Icons.public)),
                  IconButton(
                      tooltip: 'Recentrer sur Nador',
                      onPressed: () => mapController.move(nador, 7),
                      icon: const Icon(Icons.local_airport)),
                ]))),
        SizedBox(
            height: height,
            child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                    initialCenter: nador,
                    initialZoom: 7,
                    onPositionChanged: (camera, gesture) {
                      final world = (camera.zoom ?? 7) < 5;
                      if (world != worldView) setState(() => worldView = world);
                    }),
                children: [
                  if (widget.mapTiles)
                    TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.hamzakiry.nador_flight_monitor'),
                  if (worldView)
                    CircleLayer(
                        circles: visible
                            .where((f) => f.hasPosition)
                            .map((f) => CircleMarker(
                                point: LatLng(f.latitude!, f.longitude!),
                                radius: 1.7,
                                color: const Color(0xff1264a3)))
                            .toList()),
                  MarkerLayer(markers: [
                    const Marker(
                        point: nador,
                        width: 30,
                        height: 30,
                        child: Icon(Icons.local_airport)),
                    ...visible
                        .where((f) =>
                            f.hasPosition &&
                            (!worldView || f.id == selected?.id))
                        .map((f) => Marker(
                            point: LatLng(f.latitude!, f.longitude!),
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
        Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
                worldView
                    ? 'Vue mondiale : points. Zoomez pour sélectionner un avion.'
                    : 'Connexion Internet nécessaire pour le fond de carte.',
                style: const TextStyle(fontSize: 11, color: Colors.black54))),
      ]));

  Widget flightList(List<Flight> visible) => Card(
      margin: EdgeInsets.zero,
      child: visible.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24), child: Text('Aucun vol trouvé.'))
          : SizedBox(
              height: 380,
              child: ListView.builder(
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final f = visible[index];
                    return ListTile(
                        selected: selected?.id == f.id,
                        selectedTileColor: const Color(0xffe4eff9),
                        leading: Icon(
                            f.status == 'Au sol'
                                ? Icons.flight_land
                                : Icons.flight,
                            color: Colors.blue.shade800),
                        title: Text(f.number,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(f.live
                            ? '${f.country ?? 'Pays inconnu'} • ${f.status}'
                            : '${f.origin} → ${f.destination}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => select(f));
                  })));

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
              if (!f.live) ...[
                field('Compagnie', f.airline),
                field('Trajet', '${f.origin} → ${f.destination}'),
                field('Appareil', f.aircraft)
              ],
              if (f.live) ...[
                field('Adresse ICAO24', f.id.toUpperCase()),
                field('Pays (adresse ICAO)', f.country ?? 'Non fourni'),
                field('État', f.status)
              ],
              field(
                  'Altitude barométrique',
                  f.altitudeFt == null
                      ? 'Non fournie'
                      : '${f.altitudeFt!.round()} ft'),
              field(
                  'Vitesse sol',
                  f.speedKt == null
                      ? 'Non fournie'
                      : '${f.speedKt!.round()} kt'),
              if (f.live) ...[
                field(
                    'Cap',
                    f.heading == null
                        ? 'Non fourni'
                        : '${f.heading!.round()}°'),
                field(
                    'Position',
                    f.hasPosition
                        ? '${f.latitude!.toStringAsFixed(4)}, ${f.longitude!.toStringAsFixed(4)}'
                        : 'Non fournie'),
                field(
                    'Dernière observation UTC',
                    f.observedAt
                        .toIso8601String()
                        .replaceFirst('T', ' ')
                        .split('.')
                        .first),
              ],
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
