import 'package:flutter/material.dart';

import '../services/platform_bridge.dart';
import 'browser_share_page.dart';

class BraveTvPage extends StatelessWidget {
  const BraveTvPage({super.key});
  Future<void> invoke(BuildContext context, String method) async {
    try {
      await PlatformBridge.channel.invokeMethod(method);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tus apps en la TV')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.tv, size: 72, color: Colors.cyanAccent),
        const SizedBox(height: 24),
        const Text(
          '1. Conecta la TV',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Usa el mismo Wi-Fi. Abre los ajustes de transmisión, selecciona tu TV y autoriza la duplicación si Android la ofrece. Después vuelve a ScreenLink.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => invoke(context, 'openSystemCast'),
          icon: const Icon(Icons.cast),
          label: const Text('Conectar pantalla desde Android'),
        ),
        const SizedBox(height: 28),
        const Text(
          '2. Elige la aplicación',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Cuando hayas confirmado la duplicación en Android, elige y abre la aplicación con este botón. ScreenLink no puede comprobar el estado de esa sesión del sistema.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => invoke(context, 'chooseApp'),
          icon: const Icon(Icons.open_in_new),
          label: const Text('Elegir aplicación instalada'),
        ),
        const SizedBox(height: 24),
        const Text(
          'Esta ruta puede mostrar toda la pantalla, incluidas notificaciones y otras apps. Abrir una aplicación no limita la captura a esa app. El contenido protegido puede bloquearse.',
        ),
        const Divider(height: 40),
        const Text(
          '¿Quieres compartir solo una app?',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'En el modo navegador local puedes elegir Una aplicación en Android 14+ y seleccionar la aplicación permitida por Android. El receptor debe ser un navegador WebRTC compatible abierto en la computadora; esto no convierte Google Cast en captura de una sola app.',
        ),
        OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BrowserSharePage()),
          ),
          child: const Text('Compartir una app al navegador local'),
        ),
      ],
    ),
  );
}
