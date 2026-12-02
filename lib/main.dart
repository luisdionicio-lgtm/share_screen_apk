import 'package:flutter/material.dart';

import 'features/home_page.dart';
import 'features/cast_page.dart';
import 'services/cast_controller.dart';
import 'services/platform_bridge.dart';
import 'theme/screenlink_theme.dart';
import 'widgets/neon_background.dart';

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
  final cast = CastController();
  int tab = 0;
  bool wifi = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refreshInfo();
  }

  Future<void> refreshInfo() async {
    try {
      final info = await platform.info();
      if (mounted) setState(() => wifi = info['wifi'] == true);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshInfo();
      if (cast.status.isNotEmpty) cast.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cast.dispose();
    super.dispose();
  }

  void openCast() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CastPage(controller: cast)),
  );
  Future<void> mirror() async {
    await cast.mirror();
    if (cast.error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(cast.error!)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'SCREENLINK',
        style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
      ),
    ),
    body: switch (tab) {
      0 => HomePage(
        wifi: wifi,
        onDiscover: openCast,
        onMode: (app) => app ? openCast() : mirror(),
        onVideo: openCast,
      ),
      1 => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Configuración',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.wifi),
            title: const Text('Red Wi-Fi'),
            subtitle: Text(
              wifi
                  ? 'Conectado · usa la misma red que la TV'
                  : 'Conecta el celular al Wi-Fi',
            ),
            onTap: () async {
              try {
                await PlatformBridge.channel.invokeMethod('openWifi');
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('$e')));
                }
              }
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Video y audio originales',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text(
            'Al enviar un video, la TV reproduce el archivo o enlace directamente. La calidad, los codecs y la resolución dependen del contenido y del televisor. La duplicación de pantalla y su audio los controla Android. No hay garantía de 60 FPS ni de retraso cero.',
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: openCast,
            icon: const Icon(Icons.cast),
            label: const Text('Elegir TV y controlar reproducción'),
          ),
        ],
      ),
      _ => ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'Tu pantalla, en grande',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 24),
          Text(
            '1. Enciende tu TV con Google Cast / Chromecast integrado. No instales ScreenLink en la TV.\n\n2. Conecta la TV y el celular al mismo Wi-Fi.\n\n3. En ScreenLink selecciona la TV y elige un video del celular o un enlace directo compatible.\n\n4. Para mostrar tu pantalla, pulsa Screen Mirroring y elige la TV en los ajustes de transmisión de Android. Si el fabricante no ofrece esa función, Google Home puede ofrecerla.\n\n5. Para enviar desde YouTube u otras apps compatibles, usa el botón Cast de esa app.\n\nAndroid TV debe tener Google Cast habilitado. Algunas TV con Android sin certificación no lo incluyen. Redes de invitados o aislamiento de clientes pueden bloquear la conexión. No se garantiza captura de una sola app ni contenido protegido.',
          ),
        ],
      ),
    },
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Inicio'),
        NavigationDestination(
          icon: Icon(Icons.settings_rounded),
          label: 'Configuración',
        ),
        NavigationDestination(icon: Icon(Icons.info_outline), label: 'Ayuda'),
      ],
    ),
  );
}
