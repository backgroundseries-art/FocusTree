import 'package:flutter/material.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';

// --- STATO GLOBALE ---
int currentMoney = 100;
int currentGems = 0;
int userLevel = 1;
int userXP = 0;
int globalFocusMinutes = 25;
int totalMinutesStudied = 0;
int dailyPlantsGrown = 0; // Contatore per le sfide
List<Map<String, dynamic>> myGlobalGarden = [];
List<Map<String, dynamic>> sessionHistory = [];

class PlantType {
  final String name;
  final Color color;
  final int levelRequired;
  final int price;
  PlantType({required this.name, required this.color, required this.levelRequired, this.price = 150});
}

// ELENCO PIANTE AMPLIATO
List<PlantType> allPossiblePlants = [
  PlantType(name: "Quercia Base", color: Colors.greenAccent.shade700, levelRequired: 1),
  PlantType(name: "Cactus Punk", color: Colors.limeAccent.shade400, levelRequired: 1),
  PlantType(name: "Lavanda", color: Colors.purpleAccent.shade100, levelRequired: 2),
  PlantType(name: "Girasole", color: Colors.yellowAccent.shade700, levelRequired: 3),
  PlantType(name: "Bonsai Antico", color: Colors.brown.shade300, levelRequired: 5),
  PlantType(name: "Palma Neon", color: Colors.cyanAccent.shade400, levelRequired: 7),
  PlantType(name: "Albero di Fuoco", color: Colors.redAccent, levelRequired: 10),
  PlantType(name: "Albero Cristallo", color: Colors.white, levelRequired: 15),
];

List<PlantType> unlockedPlants = [allPossiblePlants[0], allPossiblePlants[1]];
PlantType currentPlantSelection = allPossiblePlants[0];

void main() => runApp(const FocusTreeApp());

class FocusTreeApp extends StatelessWidget {
  const FocusTreeApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: const Color(0xFF001200)),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final AudioPlayer _uiPlayer = AudioPlayer();

  void _refresh() => setState(() {});

  void _playUISound(String url) async {
    try { await _uiPlayer.play(UrlSource(url)); } catch (e) { debugPrint(e.toString()); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.greenAccent.shade700,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("LV. $userLevel", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            SizedBox(width: 80, child: LinearProgressIndicator(value: userXP/100, minHeight: 4, backgroundColor: Colors.white24, color: Colors.amber)),
          ],
        ),
        actions: [
          _valutaBox(Icons.monetization_on, "$currentMoney", Colors.amberAccent),
          _valutaBox(Icons.diamond, "$currentGems", Colors.blueAccent),
          const SizedBox(width: 10),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          PomodoroGarden(onUpdate: _refresh),
          GardenView(onUpdate: _refresh),
          ShopScreen(onUpdate: _refresh, playSound: _playUISound),
          StatsScreen(onUpdate: _refresh),
          SettingsScreen(onUpdate: _refresh),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: Colors.greenAccent,
        unselectedItemColor: Colors.white24,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.bolt), label: 'Focus'),
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'Giardino'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'Shop'),
          BottomNavigationBarItem(icon: Icon(Icons.history_edu), label: 'Diario'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _valutaBox(IconData i, String t, Color c) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(20)),
    child: Row(children: [Icon(i, size: 14, color: c), const SizedBox(width: 4), Text(t, style: const TextStyle(color: Colors.white, fontSize: 11))]),
  );
}

class PomodoroGarden extends StatefulWidget {
  final VoidCallback onUpdate;
  const PomodoroGarden({super.key, required this.onUpdate});
  @override
  State<PomodoroGarden> createState() => _PomodoroGardenState();
}

class _PomodoroGardenState extends State<PomodoroGarden> with WidgetsBindingObserver {
  Timer? _timer;
  bool _running = false;
  int _remainingSeconds = globalFocusMinutes * 60;
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _player.dispose();
    super.dispose();
  }

  void _play(String url) async {
    try { await _player.stop(); await _player.play(UrlSource(url)); } catch (e) { debugPrint(e.toString()); }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_running && (state == AppLifecycleState.paused || state == AppLifecycleState.inactive)) {
      _killPlant();
    }
  }

  void _killPlant() {
    _timer?.cancel();
    _play("https://www.soundjay.com/buttons/beep-10.mp3");
    setState(() { _running = false; _remainingSeconds = globalFocusMinutes * 60; });
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: Colors.red.shade900,
      title: const Text("PIANTA MORTA! 💀", style: TextStyle(color: Colors.white)),
      content: const Text("Ti sei distratto lasciando l'app... focus interrotto."),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("HO CAPITO", style: TextStyle(color: Colors.white)))],
    ));
  }

  void _start() async {
    if (globalFocusMinutes < 10) {
      final Uri url = Uri.parse('https://www.youtube.com/watch?v=b3rNUhDqciM');
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        debugPrint("Errore video");
      }
      return; 
    }
    _play("https://www.soundjay.com/buttons/button-3.mp3");
    setState(() { _running = true; _remainingSeconds = globalFocusMinutes * 60; });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        setState(() {
          if (_remainingSeconds > 0) { _remainingSeconds--; } 
          else { _win(); }
        });
      }
    });
  }

  void _win() {
    _timer?.cancel();
    _play("https://www.soundjay.com/human/applause-01.mp3");
    setState(() {
      _running = false;
      currentMoney += 50;
      userXP += 25;
      totalMinutesStudied += globalFocusMinutes;
      dailyPlantsGrown += 1;
      if (userXP >= 100) { userLevel++; userXP = 0; }
      myGlobalGarden.add({'plantType': currentPlantSelection, 'date': DateTime.now()});
      sessionHistory.insert(0, {'date': DateTime.now(), 'minutes': globalFocusMinutes, 'plant': currentPlantSelection.name});
    });
    widget.onUpdate();
    _showWinDialog();
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.green.shade900,
        title: const Text("OTTIMO LAVORO! 🌱", style: TextStyle(color: Colors.white)),
        content: Text("La tua ${currentPlantSelection.name} è cresciuta!"),
        actions: [
          ElevatedButton.icon(
            onPressed: () => Share.share("Ho coltivato una ${currentPlantSelection.name} su FocusTree! 🌿"),
            icon: const Icon(Icons.share, size: 18),
            label: const Text("CONDIVIDI"),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK", style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_running) _remainingSeconds = globalFocusMinutes * 60;
    double progress = 1.0 - (_remainingSeconds / (globalFocusMinutes * 60));
    
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(15),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(15)),
          child: Row(
            children: [
              const Icon(Icons.emoji_events, color: Colors.amber),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("SFIDA: Coltiva 2 piante", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    Text("Progresso: $dailyPlantsGrown/2", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              if (dailyPlantsGrown >= 2) const Icon(Icons.check_circle, color: Colors.greenAccent)
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CustomPaint(size: const Size(180, 180), painter: CartoonPainter(growth: _running ? progress : 0.0, col: currentPlantSelection.color)),
                const SizedBox(height: 20),
                Text("${(_remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}", 
                     style: const TextStyle(fontSize: 70, color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                _running ? const Text("Non uscire! ⚠️", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))
                         : ElevatedButton(onPressed: _start, style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent.shade700, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)), child: const Text("PIANTA ORA", style: TextStyle(color: Colors.white, fontSize: 18))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class GardenView extends StatelessWidget {
  final VoidCallback onUpdate;
  const GardenView({super.key, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    if (myGlobalGarden.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.psychology_alt, size: 80, color: Colors.white24),
            const SizedBox(height: 20),
            const Text(
              "Non c'è nulla qui...\nper favore coltiva! 🌱",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 18, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
      itemCount: myGlobalGarden.length,
      itemBuilder: (ctx, i) {
        final p = myGlobalGarden[i]['plantType'] as PlantType;
        return Card(color: Colors.white10, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CustomPaint(size: const Size(50, 50), painter: CartoonPainter(growth: 1.0, col: p.color)),
          const SizedBox(height: 10),
          Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ]));
      },
    );
  }
}

class ShopScreen extends StatelessWidget {
  final VoidCallback onUpdate;
  final Function(String) playSound;
  const ShopScreen({super.key, required this.onUpdate, required this.playSound});
  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.all(15),
    itemCount: allPossiblePlants.length,
    itemBuilder: (ctx, i) {
      final p = allPossiblePlants[i];
      bool bought = unlockedPlants.contains(p);
      bool canAfford = currentMoney >= p.price;
      return Card(
        color: Colors.white10,
        child: ListTile(
          leading: Icon(Icons.eco, color: bought ? p.color : Colors.grey),
          title: Text(p.name, style: const TextStyle(color: Colors.white)),
          subtitle: Text(bought ? "Sbloccata" : "Richiede LV. ${p.levelRequired} e ${p.price}💰"),
          trailing: bought ? const Icon(Icons.check, color: Colors.greenAccent) : ElevatedButton(
            onPressed: (userLevel >= p.levelRequired && canAfford) ? () {
              currentMoney -= p.price;
              unlockedPlants.add(p);
              playSound("https://www.soundjay.com/buttons/button-37.mp3");
              onUpdate();
            } : null, 
            child: Text("${p.price} 💰"),
          ),
          onTap: bought ? () { currentPlantSelection = p; onUpdate(); } : null,
        ),
      );
    },
  );
}

class StatsScreen extends StatelessWidget {
  final VoidCallback onUpdate;
  const StatsScreen({super.key, required this.onUpdate});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(children: [
      const Text("DIARIO DI STUDIO 📖", style: TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Text("Minuti totali: $totalMinutesStudied", style: const TextStyle(color: Colors.white70)),
      const Divider(color: Colors.white24, height: 30),
      Expanded(child: ListView.builder(itemCount: sessionHistory.length, itemBuilder: (ctx, i) => ListTile(
        title: Text(sessionHistory[i]['plant'], style: const TextStyle(color: Colors.white)),
        subtitle: Text("${sessionHistory[i]['minutes']} min - ${sessionHistory[i]['date'].toString().substring(5,16)}"),
      ))),
    ]),
  );
}

class SettingsScreen extends StatelessWidget {
  final VoidCallback onUpdate;
  const SettingsScreen({super.key, required this.onUpdate});

  void _openTutorial() async {
    final Uri url = Uri.parse('https://www.youtube.com/watch?v=b3rNUhDqciM'); 
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint("Errore apertura tutorial");
    }
  }

  void _shareGarden() {
    int count = myGlobalGarden.length;
    Share.share("Guarda il mio giardino su FocusTree! Ho già coltivato $count piante studiando con costanza! 🌿✨");
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          const Text("IMPOSTAZIONI", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: "Minuti Focus",
              labelStyle: TextStyle(color: Colors.greenAccent),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.greenAccent)),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) { globalFocusMinutes = int.tryParse(v) ?? 25; onUpdate(); },
          ),
          const SizedBox(height: 40),
          const Divider(color: Colors.white24),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _shareGarden,
              icon: const Icon(Icons.share, color: Colors.white),
              label: const Text("CONDIVIDI IL MIO GIARDINO", style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700),
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openTutorial,
              icon: const Icon(Icons.play_circle_fill, color: Colors.white),
              label: const Text("GUARDA TUTORIAL", style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            ),
          ),
        ],
      ),
    );
  }
}

class CartoonPainter extends CustomPainter {
  final double growth; final Color col;
  CartoonPainter({required this.growth, required this.col});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.brown.shade900;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.35, size.height * 0.8, size.width * 0.3, size.height * 0.2), const Radius.circular(10)), p);
    final s = Paint()..color = Colors.brown.shade400..strokeWidth = 10..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(size.width/2, size.height*0.8), Offset(size.width/2, size.height*0.8 - (size.height*0.6*growth)), s);
    if(growth > 0.1) canvas.drawCircle(Offset(size.width/2, size.height*0.8 - (size.height*0.6*growth)), 40*growth, Paint()..color = col);
  }
  @override bool shouldRepaint(CustomPainter old) => true;
}