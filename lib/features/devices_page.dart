import 'dart:async';

import 'package:flutter/material.dart';

import '../models/link_device.dart';
import '../services/platform_bridge.dart';
import '../theme/screenlink_theme.dart';
import '../widgets/link_widgets.dart';

class DevicesPage extends StatefulWidget {
  const DevicesPage({
    super.key,
    required this.platform,
    required this.onSelected,
  });
  final PlatformBridge platform;
  final void Function(LinkDevice) onSelected;
  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final Map<String, LinkDevice> devices = {};
  StreamSubscription? sub;
  Timer? timer;
  bool scanning = false;
  String? error;
  @override
  void initState() {
    super.initState();
    scan();
  }

  Future<void> scan() async {
    await sub?.cancel();
    if (!mounted) return;
    setState(() {
      scanning = true;
      error = null;
      devices.clear();
    });
    sub = widget.platform.devices.listen(
      (d) {
        if (mounted) setState(() => devices[d.address] = d);
      },
      onError: (Object e) {
        if (mounted) setState(() => error = '$e');
      },
    );
    try {
      await widget.platform.discover();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
    timer?.cancel();
    timer = Timer(const Duration(seconds: 15), stop);
  }

  Future<void> stop() async {
    timer?.cancel();
    try {
      await widget.platform.stopDiscovery();
    } catch (_) {}
    if (mounted) setState(() => scanning = false);
  }

  @override
  void dispose() {
    timer?.cancel();
    sub?.cancel();
    widget.platform.stopDiscovery().catchError((_) {});
    super.dispose();
  }

  Future<void> manual() async {
    final host = TextEditingController();
    final port = TextEditingController();
    String? validation;
    final result = await showDialog<LinkDevice>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Conectar por dirección'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Copia la IP y el puerto que muestra ScreenLink en tu TV.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: host,
                decoration: const InputDecoration(
                  labelText: 'IP de la TV',
                  hintText: '192.168.1.20',
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: port,
                decoration: InputDecoration(
                  labelText: 'Puerto',
                  errorText: validation,
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final p = int.tryParse(port.text);
                final parts = host.text.trim().split('.');
                if (p == null ||
                    p < 1 ||
                    p > 65535 ||
                    parts.length != 4 ||
                    parts.any(
                      (v) =>
                          int.tryParse(v) == null ||
                          int.parse(v) < 0 ||
                          int.parse(v) > 255,
                    )) {
                  refresh(
                    () => validation = 'Ingresa una IPv4 y un puerto válidos',
                  );
                  return;
                }
                Navigator.pop(
                  context,
                  LinkDevice(
                    name: 'TV ScreenLink',
                    host: host.text.trim(),
                    port: p,
                  ),
                );
              },
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );
    // Controllers live until the dialog route finishes its animation.
    if (result != null) widget.onSelected(result);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dispositivos cercanos')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.radar_rounded, size: 100, color: Colors.cyanAccent),
        const SizedBox(height: 20),
        Text(
          scanning
              ? 'Buscando receptores ScreenLink…'
              : '${devices.length} receptores encontrados',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (scanning) const LinearProgressIndicator(),
        const SizedBox(height: 16),
        const Text(
          'Abre ScreenLink en tu Android TV en modo receptor. Ambos dispositivos deben estar en la misma red Wi-Fi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: LinkColors.secondary),
        ),
        const SizedBox(height: 24),
        if (error != null)
          Text(error!, style: const TextStyle(color: Colors.orangeAccent)),
        ...devices.values.map(
          (d) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LinkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tv_rounded, color: Colors.cyanAccent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          d.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${d.address}\nWebRTC · calidad según hardware',
                    style: const TextStyle(color: LinkColors.secondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => widget.onSelected(d),
                    child: const Text('Conectar'),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (devices.isEmpty && !scanning)
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: Text(
              'No se encontraron receptores. Comprueba el modo receptor en la TV o introduce su dirección. Algunas redes bloquean el descubrimiento multicast.',
            ),
          ),
        LinkButton(
          scanning ? 'Detener búsqueda' : 'Volver a buscar',
          icon: scanning ? Icons.stop_circle_outlined : Icons.search,
          onPressed: scanning ? stop : scan,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: manual,
          icon: const Icon(Icons.keyboard),
          label: const Text('Introducir IP y puerto'),
        ),
      ],
    ),
  );
}
