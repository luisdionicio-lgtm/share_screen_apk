import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../services/stream_engine.dart';
import '../widgets/link_widgets.dart';
import '../theme/screenlink_theme.dart';

class SessionPage extends StatelessWidget {
  const SessionPage({super.key, required this.engine});
  final StreamEngine engine;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: engine,
    builder: (context, _) {
      final e = engine;
      return Scaffold(
        appBar: AppBar(
          title: Text(e.receiving ? 'Receptor ScreenLink' : 'Transmisión'),
          actions: [
            IconButton(
              tooltip: 'Detener sesión',
              onPressed: e.stop,
              icon: const Icon(Icons.stop_circle_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: e.receiving && e.live && e.rendererReady
              ? Stack(
                  children: [
                    Positioned.fill(
                      child: RTCVideoView(
                        e.renderer,
                        objectFit:
                            RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      right: 12,
                      child: FilledButton.icon(
                        onPressed: e.stop,
                        icon: const Icon(Icons.stop),
                        label: const Text('Desconectar'),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(24),
                      children: [
                        Icon(
                          e.receiving ? Icons.tv_rounded : Icons.cast_connected,
                          size: 88,
                          color: Colors.cyanAccent,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _status(e.state),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: e.live ? LinkColors.green : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (e.receiving && e.state == LinkState.waiting)
                          LinkCard(
                            child: Column(
                              children: [
                                const Text(
                                  'En tu celular, busca este receptor',
                                ),
                                const SizedBox(height: 12),
                                SelectableText(
                                  e.address ?? '',
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'PIN ${e.pin}',
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 6,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Misma red Wi-Fi · conserva esta pantalla abierta',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        if (!e.receiving)
                          LinkCard(
                            child: Column(
                              children: [
                                Text(
                                  e.peerName ?? 'Sin televisor',
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  e.appCast
                                      ? 'AppCast · selección privada de Android'
                                      : 'Pantalla completa',
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  '${e.resolution}\n${e.fps?.toStringAsFixed(0) ?? '—'} FPS · ${e.bitrateMbps?.toStringAsFixed(1) ?? '—'} Mbps',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'RTT de red: ${e.rttMs?.toStringAsFixed(0) ?? '—'} ms',
                                ),
                                const Text(
                                  'RTT no mide el retraso total de la imagen.',
                                  style: TextStyle(color: LinkColors.secondary),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        if (e.error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              e.error!,
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                              ),
                            ),
                          ),
                        if (e.live && !e.receiving)
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                if (e.settings.microphone ||
                                    e.settings.internalAudio)
                                  FilledButton.tonalIcon(
                                    onPressed: e.toggleAudio,
                                    icon: Icon(
                                      e.muted ? Icons.mic_off : Icons.mic,
                                    ),
                                    label: Text(
                                      e.muted ? 'Activar audio' : 'Silenciar',
                                    ),
                                  ),
                                FilledButton.tonalIcon(
                                  onPressed: e.togglePause,
                                  icon: Icon(
                                    e.state == LinkState.paused
                                        ? Icons.play_arrow
                                        : Icons.pause,
                                  ),
                                  label: Text(
                                    e.state == LinkState.paused
                                        ? 'Reanudar'
                                        : 'Pausar',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 24),
                        LinkButton(
                          'Detener y volver',
                          icon: Icons.stop,
                          onPressed: () async {
                            await e.stop();
                            if (context.mounted) Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      );
    },
  );
  String _status(LinkState state) => switch (state) {
    LinkState.idle => 'Sesión finalizada',
    LinkState.waiting => 'Listo para recibir',
    LinkState.pairing => 'Emparejando con la TV…',
    LinkState.capturing => 'Autoriza la captura en Android',
    LinkState.connecting => 'Estableciendo video…',
    LinkState.live => 'TRANSMITIENDO',
    LinkState.paused => 'En pausa',
    LinkState.interrupted => 'Recuperando conexión…',
  };
}
