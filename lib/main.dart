import 'dart:async';

import 'package:flutter/material.dart';

import 'features/home_page.dart';
import 'features/mode_page.dart';
import 'widgets/neon_background.dart';
import 'features/settings_page.dart';
import 'features/devices_page.dart';
import 'features/connection_page.dart';
import 'features/session_page.dart';
import 'models/link_device.dart';
import 'services/link_settings.dart';
import 'services/platform_bridge.dart';
import 'services/stream_engine.dart';
import 'theme/screenlink_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ScreenLinkApp());
}

class ScreenLinkApp extends StatelessWidget {
  const ScreenLinkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ScreenLink',
    debugShowCheckedModeBanner: false,
    theme: screenLinkTheme(),
    builder: (context, child) => NeonBackground(child: child!),
    home: const ScreenLinkShell(),
  );
}

class ScreenLinkShell extends StatefulWidget {
  const ScreenLinkShell({super.key});
  @override
  State<ScreenLinkShell> createState() => _ScreenLinkShellState();
}

class _ScreenLinkShellState extends State<ScreenLinkShell>
    with WidgetsBindingObserver {
  final platform = PlatformBridge();
  final settings = LinkSettings();
  late final engine = StreamEngine(platform, settings);
  int tab = 0;
  bool wifi = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    settings.load();
    refreshInfo(autoReceiver: true);
  }

  Future<void> refreshInfo({bool autoReceiver = false}) async {
    try {
      final info = await platform.info();
      if (!mounted) return;
      setState(() => wifi = info['wifi'] == true);
      if (autoReceiver && info['tv'] == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) => receive());
      }
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshInfo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(engine.stop());
    super.dispose();
  }

  Future<void> receive() async {
    if (engine.active) {
      session();
      return;
    }
    await engine.startReceiver();
    if (mounted) session();
  }

  void session() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SessionPage(engine: engine)),
    );
  }

  void discover([bool? app]) {
    if (engine.active) {
      session();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DevicesPage(
          platform: platform,
          onSelected: (d) {
            if (app != null) {
              connect(d, app);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ModePage(
                    deviceName: d.name,
                    onSelected: (mode) => connect(d, mode),
                  ),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  void connect(LinkDevice device, bool app) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConnectionPage(
          device: device,
          settings: settings,
          appCast: app,
          onStart: (pin, mode) async {
            final starting = engine.startSender(device, pin, singleApp: mode);
            session();
            await starting;
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: engine,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text(
          'SCREENLINK',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        actions: [
          if (engine.active)
            IconButton(
              tooltip: 'Ver sesión activa',
              onPressed: session,
              icon: const Icon(Icons.cast_connected, color: LinkColors.green),
            ),
        ],
      ),
      body: switch (tab) {
        0 => HomePage(
          wifi: wifi,
          onDiscover: discover,
          onMode: discover,
          onReceive: receive,
        ),
        1 => SettingsPage(settings: settings, locked: engine.active),
        _ => ListView(
          padding: const EdgeInsets.all(24),
          children: const [
            Text(
              'Tu pantalla, en grande',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 24),
            Text(
              '1. Instala ScreenLink en tu Android TV o Google TV.\n\n2. Abre el modo receptor en la TV.\n\n3. Conecta el celular y la TV al mismo Wi-Fi.\n\n4. Busca la TV, ingresa su PIN y autoriza compartir pantalla.\n\nPuedes usar IP y puerto si tu router bloquea el descubrimiento automático. Las redes de invitados pueden impedir la comunicación.',
            ),
            SizedBox(height: 24),
            Text(
              'Android primero · WebRTC local\n\nLa calidad depende del hardware y del Wi-Fi. RTT mide ida y vuelta de red; no mide el retraso total de video. El contenido protegido puede bloquear su captura.\n\niPhone e iOS: fase posterior con ReplayKit. Audio interno: Android 10+ y aplicaciones que permiten captura. El micrófono es opcional.',
            ),
          ],
        ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Configuración',
          ),
          NavigationDestination(icon: Icon(Icons.info_outline), label: 'Ayuda'),
        ],
      ),
    ),
  );
}
