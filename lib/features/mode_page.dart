import 'package:flutter/material.dart';

import '../widgets/link_widgets.dart';
import '../theme/screenlink_theme.dart';

class ModePage extends StatelessWidget {
  const ModePage({
    super.key,
    required this.deviceName,
    required this.onSelected,
  });
  final String deviceName;
  final void Function(bool) onSelected;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Selecciona el modo')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(deviceName, style: const TextStyle(color: LinkColors.secondary)),
        const SizedBox(height: 24),
        _mode(
          'Screen Mirroring',
          'Comparte toda tu pantalla',
          Icons.screenshot_monitor_rounded,
          false,
        ),
        const SizedBox(height: 24),
        _mode(
          'AppCast',
          'Comparte una aplicación con el selector oficial de Android 14+',
          Icons.apps_rounded,
          true,
        ),
      ],
    ),
  );
  Widget _mode(String name, String subtitle, IconData icon, bool app) =>
      InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => onSelected(app),
        child: LinkCard(
          color: app ? LinkColors.purple : LinkColors.blue,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 68,
                  color: app ? const Color(0xFFB69AFF) : Colors.cyanAccent,
                ),
                const SizedBox(height: 24),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(subtitle, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
}
