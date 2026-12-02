import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../models/link_device.dart';
import 'link_settings.dart';
import 'platform_bridge.dart';

enum LinkState {
  idle,
  waiting,
  pairing,
  capturing,
  connecting,
  live,
  paused,
  interrupted,
}

/// Local signaling only. Media travels over WebRTC DTLS-SRTP, never through a cloud.
class StreamEngine extends ChangeNotifier {
  StreamEngine(this.platform, this.settings);
  final PlatformBridge platform;
  final LinkSettings settings;
  LinkState state = LinkState.idle;
  String? error;
  String? peerName;
  String? pin;
  String? address;
  bool receiving = false;
  bool muted = false;
  bool appCast = false;
  String resolution = '—';
  double? fps;
  double? rttMs;
  double? bitrateMbps;
  final renderer = RTCVideoRenderer();
  bool rendererReady = false;
  RTCPeerConnection? _peer;
  MediaStream? _capture;
  MediaStream? _microphone;
  WebSocket? _socket;
  HttpServer? _server;
  StreamSubscription? _socketSub;
  Timer? _statsTimer;
  Timer? _connectTimeout;
  Timer? _retryTimer;
  bool _remoteSet = false;
  bool _stopping = false;
  int _generation = 0;
  final List<RTCIceCandidate> _pending = [];
  Future<void> _messageQueue = Future.value();
  bool get active =>
      _peer != null ||
      _server != null ||
      state == LinkState.pairing ||
      state == LinkState.capturing;
  bool get live => state == LinkState.live || state == LinkState.paused;
  void _notify() => notifyListeners();
  void _send(Map<String, dynamic> data) {
    if (_socket?.readyState == WebSocket.open) _socket!.add(jsonEncode(data));
  }

  Future<void> initializeRenderer() async {
    if (rendererReady) return;
    await renderer.initialize();
    rendererReady = true;
  }

  Future<void> _createPeer() async {
    _remoteSet = false;
    _pending.clear();
    _peer = await createPeerConnection({
      'iceServers': [],
      'sdpSemantics': 'unified-plan',
    });
    _peer!.onIceCandidate = (c) {
      if (c.candidate != null) {
        _send({'type': 'candidate', 'candidate': c.toMap()});
      }
    };
    _peer!.onTrack = (e) async {
      if (receiving && e.streams.isNotEmpty) {
        await initializeRenderer();
        renderer.srcObject = e.streams.first;
        _notify();
      }
    };
    _peer!.onConnectionState = (s) {
      if (_stopping) return;
      if (s == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _connectTimeout?.cancel();
        _retryTimer?.cancel();
        state = LinkState.live;
        error = null;
        _statsTimer?.cancel();
        _statsTimer = Timer.periodic(
          const Duration(seconds: 2),
          (_) => _stats(),
        );
      } else if (s ==
          RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        state = LinkState.interrupted;
        error = 'Conexión interrumpida. Comprueba el Wi-Fi.';
        if (!receiving && settings.reconnect) {
          _retryTimer?.cancel();
          _retryTimer = Timer(const Duration(seconds: 3), () => _restartIce());
        }
      } else if (s == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        unawaited(
          _fail(
            'No se pudo establecer WebRTC. Verifica que el router permita comunicación entre dispositivos.',
          ),
        );
      }
      _notify();
    };
  }

  Future<void> _restartIce() async {
    try {
      if (_peer == null || receiving || _stopping) return;
      final offer = await _peer!.createOffer({'iceRestart': true});
      await _peer!.setLocalDescription(offer);
      _send({'type': 'offer', 'sdp': offer.sdp});
      _armTimeout();
    } catch (e) {
      await _fail('No se pudo recuperar la sesión: $e');
    }
  }

  void _armTimeout({int seconds = 25}) {
    _connectTimeout?.cancel();
    _connectTimeout = Timer(
      Duration(seconds: seconds),
      () => _fail('La TV no respondió. Revisa la red y vuelve a conectar.'),
    );
  }

  Future<void> startReceiver() async {
    await stop();
    error = null;
    receiving = true;
    pin = (100000 + Random.secure().nextInt(900000)).toString();
    await initializeRenderer();
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      final ips = interfaces
          .expand((i) => i.addresses)
          .where((a) => !a.isLoopback)
          .map((a) => a.address)
          .toList();
      final info = await platform.info();
      final ip =
          info['ip'] as String? ??
          (ips.isEmpty ? 'IP no disponible' : ips.first);
      address = '$ip:${_server!.port}';
      _server!.listen(
        _handleRequest,
        onError: (Object e) => _fail('Error del receptor: $e'),
      );
      await platform.advertise(_server!.port);
      state = LinkState.waiting;
      _notify();
    } catch (e) {
      await _fail('No se pudo abrir el receptor: $e');
    }
  }

  final Map<String, int> _attempts = {};
  Future<void> _handleRequest(HttpRequest request) async {
    bool ownsSession = false;
    WebSocket? requestSocket;
    try {
      if (request.uri.path != '/screenlink' ||
          !WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      if (_socket != null) {
        request.response.statusCode = HttpStatus.conflict;
        await request.response.close();
        return;
      }
      final host = request.connectionInfo?.remoteAddress.address ?? '';
      if ((_attempts[host] ?? 0) >= 5) {
        request.response.statusCode = HttpStatus.tooManyRequests;
        await request.response.close();
        return;
      }
      // PIN is not placed in a URL or discovery broadcast.
      final ws = await WebSocketTransformer.upgrade(request);
      requestSocket = ws;
      final stream = StreamIterator(ws);
      final arrived = await stream.moveNext().timeout(
        const Duration(seconds: 10),
      );
      if (!arrived) {
        await ws.close();
        return;
      }
      if (stream.current is! String ||
          (stream.current as String).length > 1024) {
        throw const FormatException('Solicitud inválida');
      }
      final hello = jsonDecode(stream.current as String) as Map;
      if (hello['type'] != 'pair' || hello['pin'] != pin) {
        _attempts[host] = (_attempts[host] ?? 0) + 1;
        ws.add(jsonEncode({'type': 'error', 'message': 'PIN incorrecto'}));
        await ws.close();
        return;
      }
      if (_socket != null) {
        await ws.close();
        return;
      }
      _socket = ws;
      ownsSession = true;
      ws.pingInterval = const Duration(seconds: 10);
      peerName = 'Celular Android';
      await _createPeer();
      state = LinkState.connecting;
      _send({'type': 'ready'});
      _armTimeout(seconds: 180);
      _notify();
      while (await stream.moveNext()) {
        await _handleMessage(stream.current);
      }
      if (!_stopping && identical(_socket, ws)) {
        await _fail('El emisor se desconectó. Abre otra vez el modo receptor.');
      }
    } catch (e) {
      // Malformed unauthenticated requests must not stop an active session.
      if (!ownsSession) {
        await requestSocket?.close();
        return;
      }
      if (!_stopping) await _fail('Error de señalización: $e');
    }
  }

  Future<void> startSender(
    LinkDevice device,
    String code, {
    required bool singleApp,
  }) async {
    await stop();
    final generation = _generation;
    receiving = false;
    appCast = singleApp;
    error = null;
    peerName = device.name;
    state = LinkState.pairing;
    _notify();
    try {
      if (!Platform.isAndroid) {
        throw UnsupportedError(
          'La captura completa está habilitada en Android. iPhone requiere la futura extensión ReplayKit.',
        );
      }
      final info = await platform.info();
      if (singleApp && (info['sdk'] as int? ?? 0) < 34) {
        throw UnsupportedError(
          'AppCast requiere Android 14 o posterior. Usa pantalla completa.',
        );
      }
      final ready = Completer<void>();
      _socket = await WebSocket.connect(
        Uri(
          scheme: 'ws',
          host: device.host,
          port: device.port,
          path: '/screenlink',
        ).toString(),
      ).timeout(const Duration(seconds: 8));
      _socket!.pingInterval = const Duration(seconds: 10);
      _socketSub = _socket!.listen(
        (data) {
          _messageQueue = _messageQueue
              .then((_) async {
                final message =
                    jsonDecode(data as String) as Map<String, dynamic>;
                if (message['type'] == 'ready') {
                  if (!ready.isCompleted) ready.complete();
                } else if (message['type'] == 'error') {
                  if (!ready.isCompleted) {
                    ready.completeError(
                      StateError(message['message'] as String),
                    );
                  }
                } else {
                  await _handleMessage(data);
                }
              })
              .catchError((Object e) async {
                if (!ready.isCompleted) {
                  ready.completeError(e);
                } else {
                  await _fail('Señalización inválida: $e');
                }
              });
        },
        onDone: () {
          if (!ready.isCompleted) {
            ready.completeError(
              StateError('La TV cerró la conexión. Revisa el PIN.'),
            );
          } else if (!_stopping) {
            unawaited(_fail('La TV se desconectó.'));
          }
        },
        onError: (Object e) {
          if (!ready.isCompleted) {
            ready.completeError(e);
          } else if (!_stopping) {
            unawaited(_fail('Conexión cerrada: $e'));
          }
        },
      );
      _send({'type': 'pair', 'pin': code});
      await ready.future.timeout(const Duration(seconds: 10));
      state = LinkState.capturing;
      _notify();
      // Android consent must precede starting a mediaProjection foreground service.
      if (settings.internalAudio || settings.microphone) {
        if (!await platform.requestAudioPermission()) {
          throw StateError(
            'Se necesita permiso de audio para la opción seleccionada. Puedes desactivarlo en Configuración.',
          );
        }
      }
      final granted = await Helper.requestCapturePermission(
        fullScreenOnly: !singleApp,
      );
      if (generation != _generation) return;
      if (!granted) throw StateError('No autorizaste compartir la pantalla.');
      await platform.startCaptureService(microphone: settings.microphone);
      _capture = await navigator.mediaDevices.getDisplayMedia({
        'video': {'height': settings.height, 'frameRate': settings.fps},
        'audio': settings.internalAudio,
      });
      for (final track in _capture!.getVideoTracks()) {
        track.onEnded = () {
          if (!_stopping) {
            unawaited(_fail('Android finalizó la captura de pantalla.'));
          }
        };
      }
      if (settings.microphone && !settings.internalAudio) {
        _microphone = await navigator.mediaDevices.getUserMedia({
          'audio': true,
          'video': false,
        });
      }
      await _createPeer();
      for (final track in _capture!.getVideoTracks()) {
        final sender = await _peer!.addTrack(track, _capture!);
        final p = sender.parameters;
        p.encodings = [
          RTCRtpEncoding(
            maxBitrate: settings.bitrate,
            maxFramerate: settings.fps,
          ),
        ];
        await sender.setParameters(p);
      }
      if (_microphone != null) {
        for (final track in _microphone!.getAudioTracks()) {
          await _peer!.addTrack(track, _microphone!);
        }
      }
      for (final track in _capture!.getAudioTracks()) {
        await _peer!.addTrack(track, _capture!);
      }
      final offer = await _peer!.createOffer();
      await _peer!.setLocalDescription(offer);
      _send({'type': 'offer', 'sdp': offer.sdp});
      state = LinkState.connecting;
      _armTimeout();
      _notify();
    } catch (e) {
      await _fail('No se pudo transmitir: $e');
    }
  }

  Future<void> _handleMessage(dynamic raw) async {
    if (raw is! String || raw.length > 262144) {
      throw const FormatException('Mensaje inválido');
    }
    final m = jsonDecode(raw) as Map<String, dynamic>;
    switch (m['type']) {
      case 'offer':
        if (!receiving || _peer == null) return;
        await _peer!.setRemoteDescription(
          RTCSessionDescription(m['sdp'] as String, 'offer'),
        );
        await _flushIce();
        final answer = await _peer!.createAnswer();
        await _peer!.setLocalDescription(answer);
        _send({'type': 'answer', 'sdp': answer.sdp});
      case 'answer':
        if (receiving || _peer == null) return;
        await _peer!.setRemoteDescription(
          RTCSessionDescription(m['sdp'] as String, 'answer'),
        );
        await _flushIce();
      case 'candidate':
        final c = m['candidate'] as Map;
        final candidate = RTCIceCandidate(
          c['candidate'] as String?,
          c['sdpMid'] as String?,
          c['sdpMLineIndex'] as int?,
        );
        if (_remoteSet && _peer != null) {
          await _peer!.addCandidate(candidate);
        } else {
          _pending.add(candidate);
        }
      case 'stop':
        await _fail('La sesión fue detenida por el otro dispositivo.');
      case 'pause':
        state = m['paused'] == true ? LinkState.paused : LinkState.live;
        _notify();
    }
  }

  Future<void> _flushIce() async {
    _remoteSet = true;
    for (final c in _pending) {
      await _peer!.addCandidate(c);
    }
    _pending.clear();
  }

  Future<void> togglePause() async {
    if (receiving || !live) return;
    final pause = state != LinkState.paused;
    for (final t in _capture?.getTracks() ?? <MediaStreamTrack>[]) {
      t.enabled = !pause && (t.kind != 'audio' || !muted);
    }
    for (final t in _microphone?.getTracks() ?? <MediaStreamTrack>[]) {
      t.enabled = !pause && !muted;
    }
    state = pause ? LinkState.paused : LinkState.live;
    _send({'type': 'pause', 'paused': pause});
    _notify();
  }

  void toggleAudio() {
    muted = !muted;
    for (final t in [
      ...?_microphone?.getAudioTracks(),
      ...?_capture?.getAudioTracks(),
    ]) {
      t.enabled = !muted && state != LinkState.paused;
    }
    _notify();
  }

  int? _lastBytes;
  DateTime? _lastStats;
  Future<void> _stats() async {
    try {
      if (!receiving && Platform.isAndroid && !await platform.captureActive()) {
        await _fail(
          'Android detuvo la captura de pantalla. Vuelve a autorizarla para continuar.',
        );
        return;
      }
      final reports = await _peer?.getStats() ?? [];
      final now = DateTime.now();
      for (final r in reports) {
        final v = r.values;
        if ((r.type == 'outbound-rtp' || r.type == 'inbound-rtp') &&
            (v['kind'] == 'video' || v['mediaType'] == 'video')) {
          if (v['frameWidth'] != null) {
            resolution = '${v['frameWidth']} × ${v['frameHeight']}';
          }
          fps = (v['framesPerSecond'] as num?)?.toDouble();
          final bytes = (v[receiving ? 'bytesReceived' : 'bytesSent'] as num?)
              ?.toInt();
          if (bytes != null && _lastBytes != null && _lastStats != null) {
            bitrateMbps =
                (bytes - _lastBytes!) *
                8 /
                now.difference(_lastStats!).inMilliseconds /
                1000;
          }
          _lastBytes = bytes;
        }
        if (r.type == 'candidate-pair' &&
            v['state'] == 'succeeded' &&
            v['currentRoundTripTime'] != null) {
          rttMs = (v['currentRoundTripTime'] as num).toDouble() * 1000;
        }
      }
      _lastStats = now;
      _notify();
    } catch (_) {
      /* Missing stats never become invented measurements. */
    }
  }

  Future<void> _fail(String message) async {
    await stop();
    error = message;
    _notify();
  }

  Future<void> stop() async {
    if (_stopping) return;
    _stopping = true;
    _generation++;
    _statsTimer?.cancel();
    _connectTimeout?.cancel();
    _retryTimer?.cancel();
    final failures = <String>[];
    Future<void> release(Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        failures.add('$e');
      }
    }

    try {
      _send({'type': 'stop'});
      final sub = _socketSub;
      _socketSub = null;
      await release(() async {
        await sub?.cancel();
      });
      final socket = _socket;
      _socket = null;
      await release(() async {
        await socket?.close().timeout(const Duration(seconds: 2));
      });
      final server = _server;
      _server = null;
      await release(() async {
        await server?.close(force: true);
      });
      for (final stream in [_capture, _microphone]) {
        if (stream == null) continue;
        for (final track in stream.getTracks()) {
          await release(track.stop);
        }
        await release(stream.dispose);
      }
      _capture = null;
      _microphone = null;
      final peer = _peer;
      _peer = null;
      await release(() async {
        await peer?.close();
      });
      await release(() async {
        await peer?.dispose();
      });
      if (rendererReady) renderer.srcObject = null;
      await release(platform.stopCaptureService);
      await release(platform.unadvertise);
    } finally {
      _pending.clear();
      _attempts.clear();
      _remoteSet = false;
      _lastBytes = null;
      _lastStats = null;
      fps = null;
      rttMs = null;
      bitrateMbps = null;
      resolution = '—';
      muted = false;
      state = LinkState.idle;
      if (failures.isNotEmpty) {
        error = 'La sesión terminó con un error de limpieza: ${failures.first}';
      }
      _stopping = false;
      _notify();
    }
  }
}
