import 'package:flutter/material.dart';

import '../services/link_settings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.settings, required this.locked});
  final LinkSettings settings;
  final bool locked;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Configuración',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          initialValue: settings.quality,
          decoration: const InputDecoration(
            labelText: 'Calidad máxima solicitada',
          ),
          items: [
            'Automática',
            '720p',
            '1080p',
          ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: locked
              ? null
              : (v) {
                  settings.quality = v!;
                  settings.save();
                },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          initialValue: settings.fps,
          decoration: const InputDecoration(labelText: 'Límite de FPS'),
          items: [30, 60]
              .map((v) => DropdownMenuItem(value: v, child: Text('$v FPS')))
              .toList(),
          onChanged: locked
              ? null
              : (v) {
                  settings.fps = v!;
                  settings.save();
                },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Audio de las aplicaciones'),
          subtitle: const Text(
            'Android 10+. Solo apps que permiten AudioPlaybackCapture; DRM y algunas apps bloquean el sonido.',
          ),
          value: settings.internalAudio,
          onChanged: locked
              ? null
              : (v) {
                  settings.internalAudio = v;
                  if (v) settings.microphone = false;
                  settings.save();
                },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Audio del micrófono'),
          subtitle: const Text(
            'Requiere permiso. No equivale al audio interno de las aplicaciones.',
          ),
          value: settings.microphone,
          onChanged: locked
              ? null
              : (v) {
                  settings.microphone = v;
                  if (v) settings.internalAudio = false;
                  settings.save();
                },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Recuperar conexión'),
          subtitle: const Text(
            'Reintenta ICE si se interrumpe el Wi-Fi. No evita volver a autorizar capturas finalizadas.',
          ),
          value: settings.reconnect,
          onChanged: locked
              ? null
              : (v) {
                  settings.reconnect = v;
                  settings.save();
                },
        ),
        const SizedBox(height: 20),
        const Text(
          'WebRTC adapta el bitrate a la red y al hardware. La resolución y los FPS efectivos aparecen durante la transmisión. 4K no está habilitado sin validar hardware compatible. La latencia cero no es posible.',
        ),
        if (locked)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Detén la sesión para cambiar los ajustes.'),
          ),
      ],
    ),
  );
}
