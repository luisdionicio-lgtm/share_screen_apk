import 'package:flutter/material.dart';

import '../models/link_device.dart';
import '../services/link_settings.dart';
import '../widgets/link_widgets.dart';

class ConnectionPage extends StatefulWidget {
  const ConnectionPage({
    super.key,
    required this.device,
    required this.settings,
    required this.appCast,
    required this.onStart,
  });
  final LinkDevice device;
  final LinkSettings settings;
  final bool appCast;
  final Future<void> Function(String, bool) onStart;
  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> {
  final pin = TextEditingController();
  late bool appCast = widget.appCast;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Preparar transmisión')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        LinkCard(
          child: Column(
            children: [
              const Icon(
                Icons.connected_tv,
                size: 48,
                color: Colors.cyanAccent,
              ),
              const SizedBox(height: 12),
              Text(widget.device.name, style: const TextStyle(fontSize: 22)),
              Text(widget.device.address),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          '¿Qué deseas compartir?',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Pantalla'),
              icon: Icon(Icons.screenshot_monitor),
            ),
            ButtonSegment(
              value: true,
              label: Text('AppCast'),
              icon: Icon(Icons.apps),
            ),
          ],
          selected: {appCast},
          onSelectionChanged: busy
              ? null
              : (v) => setState(() => appCast = v.first),
        ),
        const SizedBox(height: 16),
        Text(
          appCast
              ? 'Android 14+ abrirá su selector oficial. Elige «Una aplicación». ScreenLink no puede ver ni elegir esa lista por ti.'
              : 'Android te pedirá autorización para compartir toda la pantalla. Evita mostrar información privada.',
        ),
        const SizedBox(height: 24),
        TextField(
          controller: pin,
          enabled: !busy,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: InputDecoration(
            labelText: 'PIN de seis dígitos de la TV',
            errorText: error,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${widget.settings.quality} · hasta ${widget.settings.fps} FPS\nAudio: ${widget.settings.internalAudio
              ? 'aplicaciones compatibles'
              : widget.settings.microphone
              ? 'micrófono'
              : 'desactivado'}',
        ),
        const SizedBox(height: 24),
        LinkButton(
          busy ? 'Conectando…' : 'Iniciar transmisión',
          icon: Icons.cast_connected,
          onPressed: busy
              ? null
              : () async {
                  if (!RegExp(r'^\d{6}$').hasMatch(pin.text.trim())) {
                    setState(
                      () =>
                          error = 'Escribe los seis dígitos mostrados en la TV',
                    );
                    return;
                  }
                  setState(() {
                    busy = true;
                    error = null;
                  });
                  await widget.onStart(pin.text.trim(), appCast);
                  if (mounted) setState(() => busy = false);
                },
        ),
        const SizedBox(height: 20),
        const Text(
          'El audio interno solo se comparte cuando la aplicación lo permite. Contenido protegido por DRM puede aparecer negro.',
        ),
      ],
    ),
  );
}
