import 'package:flutter/material.dart';

import 'browser_share_page.dart';
import 'brave_tv_page.dart';

import '../services/cast_controller.dart';
import '../widgets/link_widgets.dart';
import '../theme/screenlink_theme.dart';

class CastPage extends StatefulWidget {
  const CastPage({super.key, required this.controller});
  final CastController controller;
  @override
  State<CastPage> createState() => _CastPageState();
}

class _CastPageState extends State<CastPage> {
  final url = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.controller.start();
  }

  @override
  void dispose() {
    url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      return Scaffold(
        appBar: AppBar(title: const Text('Conectar con tu TV')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BraveTvPage()),
              ),
              icon: const Icon(Icons.tv),
              label: const Text('Mostrar una app en la TV'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BrowserSharePage()),
              ),
              icon: const Icon(Icons.web),
              label: const Text('Compartir pantalla a Brave · red local'),
            ),
            const Icon(Icons.cast_rounded, size: 76, color: Colors.cyanAccent),
            const SizedBox(height: 20),
            const Text(
              'Sin instalar apps en la TV',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Enciende tu Android TV / Google TV con Google Cast integrado y conecta ambos al mismo Wi-Fi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: LinkColors.secondary),
            ),
            const SizedBox(height: 24),
            LinkButton(
              'Seleccionar TV · Google Cast',
              icon: Icons.connected_tv,
              onPressed: c.busy ? null : c.choose,
            ),
            const SizedBox(height: 20),
            LinkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: c.connected ? LinkColors.green : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.connected
                        ? 'Conectado al receptor integrado de la TV'
                        : c.status['connecting'] == true
                        ? 'Conectando…'
                        : 'Selecciona una TV para enviar videos',
                  ),
                  if (c.connected) ...[
                    const SizedBox(height: 12),
                    Text(
                      c.status['title'] as String? ??
                          c.selectedName ??
                          'Selecciona el video que deseas reproducir',
                    ),
                    if (c.status['buffering'] == true)
                      const Text('Cargando video en la TV…'),
                    if (c.status['idleReason'] == 4)
                      const Text(
                        'La TV no pudo reproducir el contenido. Comprueba formato y red.',
                        style: TextStyle(color: Colors.orangeAccent),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: c.busy ? null : c.togglePlayback,
                          icon: Icon(
                            c.playing ? Icons.pause : Icons.play_arrow,
                          ),
                          label: Text(c.playing ? 'Pausar' : 'Reproducir'),
                        ),
                        IconButton(
                          tooltip: 'Retroceder 10 segundos',
                          onPressed: c.busy ? null : () => c.seek(-10),
                          icon: const Icon(Icons.replay_10),
                        ),
                        IconButton(
                          tooltip: 'Avanzar 10 segundos',
                          onPressed: c.busy ? null : () => c.seek(10),
                          icon: const Icon(Icons.forward_10),
                        ),
                        TextButton(
                          onPressed: c.busy ? null : c.stopPlayback,
                          child: const Text('Detener video'),
                        ),
                        TextButton(
                          onPressed: c.busy ? null : c.disconnect,
                          child: const Text('Desconectar'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            LinkButton(
              c.busy ? 'Procesando…' : 'Elegir video del celular',
              icon: Icons.video_library_outlined,
              onPressed: c.busy || !c.connected ? null : c.pickVideo,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace directo a video',
                hintText: 'https://…/video.mp4',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: c.busy || !c.connected
                  ? null
                  : () => c.loadUrl(url.text),
              icon: const Icon(Icons.link),
              label: const Text('Enviar enlace a la TV'),
            ),
            const SizedBox(height: 24),
            LinkCard(
              color: LinkColors.purple,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Compartir pantalla o una app',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'La duplicación la inicia Android. Selecciona la TV en la pantalla del sistema y después abre la app que quieres mostrar. ScreenLink no controla esa sesión ni puede garantizar captura de una sola app. Si tu celular no ofrece la opción, Google Home puede ofrecerla.',
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: c.busy ? null : c.mirror,
                    icon: const Icon(Icons.screenshot_monitor),
                    label: const Text('Abrir transmisión de Android'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'YouTube y otras apps con Cast deben enviar su contenido desde su propio botón Cast. Los enlaces a páginas web y contenido protegido no son videos directos. La compatibilidad depende del receptor integrado y del formato.',
              style: TextStyle(color: LinkColors.secondary),
            ),
            if (c.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SelectableText(
                  c.error!,
                  style: const TextStyle(color: Colors.orangeAccent),
                ),
              ),
          ],
        ),
      );
    },
  );
}
