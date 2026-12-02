import 'package:flutter/material.dart';

import '../widgets/link_widgets.dart';
import '../theme/screenlink_theme.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.wifi,
    required this.onDiscover,
    required this.onMode,
    required this.onReceive,
  });
  final bool wifi;
  final VoidCallback onDiscover;
  final void Function(bool) onMode;
  final VoidCallback onReceive;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 24),
      const LinkLogo(),
      const SizedBox(height: 36),
      LinkButton(
        'Buscar televisores',
        icon: Icons.search_rounded,
        onPressed: onDiscover,
      ),
      const SizedBox(height: 20),
      LinkCard(
        child: Row(
          children: [
            Icon(
              Icons.wifi_rounded,
              color: wifi ? LinkColors.green : Colors.orangeAccent,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                wifi
                    ? 'Wi-Fi conectado\nCelular y TV en la misma red'
                    : 'Conecta el celular y la TV al mismo Wi-Fi',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: _mode(
              'Screen Mirroring',
              'Comparte toda tu pantalla',
              Icons.screenshot_monitor,
              false,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _mode(
              'AppCast',
              'Selector oficial de Android',
              Icons.apps_rounded,
              true,
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        onPressed: onReceive,
        icon: const Icon(Icons.tv_rounded),
        label: const Text('Usar este dispositivo como receptor'),
      ),
      const SizedBox(height: 16),
      const Text(
        'Abre ScreenLink en tu Android TV o Google TV en modo receptor. La transmisión viaja por tu red local.',
        textAlign: TextAlign.center,
        style: TextStyle(color: LinkColors.secondary),
      ),
    ],
  );
  Widget _mode(
    String title,
    String subtitle,
    IconData icon,
    bool app,
  ) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => onMode(app),
      child: LinkCard(
        color: app ? LinkColors.purple : LinkColors.blue,
        child: Column(
          children: [
            Icon(
              icon,
              size: 40,
              color: app ? const Color(0xFFB19AFF) : Colors.cyanAccent,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: LinkColors.secondary, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
