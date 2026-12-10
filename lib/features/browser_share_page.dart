import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../services/platform_bridge.dart';

class BrowserSharePage extends StatefulWidget {
  const BrowserSharePage({super.key});
  @override
  State<BrowserSharePage> createState() => _BrowserSharePageState();
}

class _BrowserSharePageState extends State<BrowserSharePage> {
  final bridge = PlatformBridge();
  HttpServer? server;
  WebSocket? socket;
  RTCPeerConnection? peer;
  MediaStream? stream;
  String? address;
  String status = 'Preparando conexión local…';
  bool busy = false;
  bool live = false;
  bool paused = false;
  bool disposed = false;
  bool remoteReady = false;
  bool singleApp = false;
  int sdk = 0;
  int sessionMinutes = 0;
  Timer? deadline;
  final pending = <RTCIceCandidate>[];
  final token = List.generate(
    24,
    (_) => Random.secure().nextInt(256),
  ).map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  void update(String value) {
    if (!disposed && mounted) setState(() => status = value);
  }

  @override
  void initState() {
    super.initState();
    prepare();
  }

  Future<void> prepare() async {
    try {
      final info = await bridge.info();
      sdk = info['sdk'] as int? ?? 0;
      final ip = info['ip'] as String?;
      if (ip == null) {
        throw StateError('Conecta el celular al Wi-Fi de la computadora.');
      }
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      if (disposed) {
        await server?.close(force: true);
        return;
      }
      address = 'http://$ip:${server!.port}/$token';
      server!.listen(handle);
      update('Abre la dirección en Brave de tu computadora.');
    } catch (e) {
      update('$e');
    }
  }

  Future<void> handle(HttpRequest request) async {
    try {
      if (request.uri.path == '/$token/ws' &&
          WebSocketTransformer.isUpgradeRequest(request)) {
        if (socket != null) {
          request.response.statusCode = 409;
          await request.response.close();
          return;
        }
        final ws = await WebSocketTransformer.upgrade(request);
        socket = ws;
        update('Navegador conectado. Pulsa Compartir pantalla en el celular.');
        await for (final raw in ws) {
          if (raw is! String || raw.length > 262144) break;
          final m = jsonDecode(raw) as Map;
          if (m['type'] == 'answer' && peer != null) {
            await peer!.setRemoteDescription(
              RTCSessionDescription(m['sdp'] as String, 'answer'),
            );
            remoteReady = true;
            for (final c in pending) {
              await peer!.addCandidate(c);
            }
            pending.clear();
          } else if (m['type'] == 'candidate') {
            final c = m['candidate'] as Map;
            final candidate = RTCIceCandidate(
              c['candidate'] as String?,
              c['sdpMid'] as String?,
              c['sdpMLineIndex'] as int?,
            );
            if (remoteReady && peer != null) {
              await peer!.addCandidate(candidate);
            } else {
              pending.add(candidate);
            }
          }
        }
        if (identical(socket, ws)) {
          socket = null;
          await stop();
          update('Navegador desconectado. Vuelve a abrir la dirección.');
        }
      } else if (request.uri.path == '/$token') {
        request.response.headers.contentType = ContentType.html;
        request.response.headers.set('Cache-Control', 'no-store');
        request.response.write('''<!doctype html><html lang="es"><meta name="viewport" content="width=device-width"><title>ScreenLink · Receptor local</title><style>body{margin:0;background:#070d1d;color:white;font:18px system-ui;text-align:center}video{width:100%;height:80vh;object-fit:contain}button{padding:14px;background:#078bff;color:white;border:0;border-radius:12px}</style><h1>SCREENLINK</h1><p id="status">Conectando al celular…</p><video autoplay playsinline muted></video><button id="full">Pantalla completa</button><script>
const video=document.querySelector('video'),label=document.getElementById('status');
const ws=new WebSocket('ws://'+location.host+location.pathname+'/ws');let pc;const waitingIce=[];
ws.onopen=()=>label.textContent='Conectado. Autoriza compartir pantalla en el celular.';
ws.onclose=()=>{label.textContent='Sesión cerrada. Recarga para volver a conectar.';if(pc)pc.close();};
ws.onmessage=async event=>{try{const m=JSON.parse(event.data);if(m.type==='offer'){
if(pc)pc.close();pc=new RTCPeerConnection({iceServers:[]});
pc.ontrack=e=>{video.srcObject=e.streams[0];video.play().catch(()=>{});};
pc.onicecandidate=e=>{if(e.candidate)ws.send(JSON.stringify({type:'candidate',candidate:e.candidate.toJSON()}));};
pc.onconnectionstatechange=()=>label.textContent='Conexión: '+pc.connectionState;
await pc.setRemoteDescription({type:'offer',sdp:m.sdp});for(const c of waitingIce.splice(0))await pc.addIceCandidate(c);await pc.setLocalDescription(await pc.createAnswer());ws.send(JSON.stringify({type:'answer',sdp:pc.localDescription.sdp}));
}else if(m.type==='candidate'){if(pc&&pc.remoteDescription)await pc.addIceCandidate(m.candidate);else waitingIce.push(m.candidate);}else if(m.type==='stop'){if(pc)pc.close();video.srcObject=null;label.textContent='Captura detenida en el celular.';}}catch(e){label.textContent='Error: '+e.message;}};
document.getElementById('full').onclick=()=>video.requestFullscreen();
</script></html>''');
        await request.response.close();
      } else {
        request.response.statusCode = 404;
        await request.response.close();
      }
    } catch (e) {
      update('Error de conexión local: $e');
    }
  }

  void send(Map<String, dynamic> m) {
    if (socket?.readyState == WebSocket.open) socket!.add(jsonEncode(m));
  }

  Future<void> start() async {
    if (busy || live || socket == null) return;
    setState(() => busy = true);
    try {
      if (!await Helper.requestCapturePermission(fullScreenOnly: !singleApp)) {
        throw StateError('Captura no autorizada.');
      }
      if (disposed || socket == null) return;
      await bridge.startCaptureService();
      stream = await navigator.mediaDevices.getDisplayMedia({
        'video': {'height': 720, 'frameRate': 30},
        'audio': false,
      });
      if (disposed) {
        await stop();
        return;
      }
      peer = await createPeerConnection({
        'iceServers': [],
        'sdpSemantics': 'unified-plan',
      });
      peer!.onIceCandidate = (c) {
        if (c.candidate != null) {
          send({'type': 'candidate', 'candidate': c.toMap()});
        }
      };
      peer!.onConnectionState = (s) => update('WebRTC: ${s.name}');
      for (final t in stream!.getTracks()) {
        await peer!.addTrack(t, stream!);
      }
      final offer = await peer!.createOffer();
      await peer!.setLocalDescription(offer);
      send({'type': 'offer', 'sdp': offer.sdp});
      live = true;
      deadline?.cancel();
      if (sessionMinutes > 0) {
        deadline = Timer(Duration(minutes: sessionMinutes), () async {
          await stop();
          update('Sesión finalizada por el temporizador.');
        });
      }
      update('Conectando video al navegador…');
    } catch (e) {
      await stop();
      update('No se pudo compartir: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> stop() async {
    deadline?.cancel();
    send({'type': 'stop'});
    final capture = stream;
    stream = null;
    if (capture != null) {
      for (final t in capture.getTracks()) {
        await t.stop();
      }
      await capture.dispose();
    }
    await peer?.close();
    await peer?.dispose();
    peer = null;
    remoteReady = false;
    pending.clear();
    live = false;
    paused = false;
    await bridge.stopCaptureService();
    update('Captura detenida.');
  }

  @override
  void dispose() {
    disposed = true;
    unawaited(stop());
    unawaited(socket?.close());
    unawaited(server?.close(force: true));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pantalla → navegador local')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.screen_share, size: 72, color: Colors.cyanAccent),
        const SizedBox(height: 24),
        const Text(
          'Celular y computadora en el mismo Wi-Fi. Abre esta dirección en Brave. La dirección da acceso a tu pantalla: compártela solo con tu receptor.',
          style: TextStyle(fontSize: 17),
        ),
        const SizedBox(height: 20),
        if (address != null)
          SelectableText(address!, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: address == null
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: address!));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Dirección copiada')),
                        );
                      }
                    },
              icon: const Icon(Icons.copy),
              label: const Text('Copiar dirección'),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Compartir una sola app'),
          subtitle: Text(
            sdk >= 34
                ? 'Elígela en el selector de Android. Oculta el resto de tus aplicaciones.'
                : 'Disponible desde Android 14',
          ),
          value: singleApp,
          onChanged: live || busy || sdk < 34
              ? null
              : (v) => setState(() => singleApp = v),
        ),
        DropdownButtonFormField<int>(
          initialValue: sessionMinutes,
          decoration: const InputDecoration(
            labelText: 'Finalizar automáticamente',
          ),
          items: const [
            DropdownMenuItem(value: 0, child: Text('Sin temporizador')),
            DropdownMenuItem(value: 5, child: Text('Después de 5 minutos')),
            DropdownMenuItem(value: 15, child: Text('Después de 15 minutos')),
            DropdownMenuItem(value: 30, child: Text('Después de 30 minutos')),
          ],
          onChanged: live || busy
              ? null
              : (v) => setState(() => sessionMinutes = v!),
        ),
        const SizedBox(height: 20),
        Text(status),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: busy || live || socket == null ? null : start,
          icon: const Icon(Icons.screen_share),
          label: Text(busy ? 'Preparando…' : 'Compartir pantalla'),
        ),
        if (live) ...[
          OutlinedButton(
            onPressed: () {
              paused = !paused;
              for (final t in stream!.getVideoTracks()) {
                t.enabled = !paused;
              }
              setState(() {});
            },
            child: Text(paused ? 'Reanudar' : 'Pausar'),
          ),
          OutlinedButton(onPressed: stop, child: const Text('Detener')),
        ],
        const SizedBox(height: 20),
        const Text(
          'Video local de pantalla o de una sola app en Android compatible, sin audio en este modo. Requiere WebRTC en el navegador. El contenido protegido puede bloquear la captura. La conexión real debe validarse en el navegador receptor.',
        ),
      ],
    ),
  );
}
