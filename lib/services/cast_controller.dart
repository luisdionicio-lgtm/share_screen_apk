import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'platform_bridge.dart';
import 'video_server.dart';

class CastController extends ChangeNotifier {
  final PlatformBridge platform = PlatformBridge();
  Map<String, dynamic> status = {};
  String? error;
  String? selectedName;
  bool busy = false;
  Timer? _timer;
  VideoServer? _server;
  bool _refreshing = false;
  bool _disposed = false;
  bool get connected => status['connected'] == true;
  bool get playing => status['playing'] == true;
  String get name => status['name'] as String? ?? 'Sin TV conectada';
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    unawaited(refresh());
    _timer ??= Timer.periodic(const Duration(seconds: 2), (_) => refresh());
  }

  Future<void> refresh() async {
    if (_refreshing || _disposed) return;
    _refreshing = true;
    try {
      status = Map<String, dynamic>.from(
        await PlatformBridge.channel.invokeMapMethod<String, dynamic>(
              'castStatus',
            ) ??
            {},
      );
    } catch (e) {
      error = 'Google Cast no está disponible: $e';
    } finally {
      _refreshing = false;
      _notify();
    }
  }

  Future<void> run(
    Future<void> Function() action, {
    bool refreshStatus = true,
  }) async {
    if (busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await action();
    } catch (e) {
      error = '$e';
    } finally {
      busy = false;
      if (refreshStatus) await refresh();
      _notify();
    }
  }

  Future<void> choose() =>
      run(() => PlatformBridge.channel.invokeMethod('castChoose'));
  Future<void> mirror() => run(
    () => PlatformBridge.channel.invokeMethod('openSystemCast'),
    refreshStatus: false,
  );
  Future<void> togglePlayback() =>
      run(() => PlatformBridge.channel.invokeMethod('castPlayPause'));
  Future<void> seek(int seconds) => run(
    () => PlatformBridge.channel.invokeMethod('castSeek', {'seconds': seconds}),
  );
  Future<void> stopPlayback() => run(() async {
    await PlatformBridge.channel.invokeMethod('castStop');
    await _closeVideo();
    selectedName = null;
  });
  Future<void> disconnect() => run(() async {
    await PlatformBridge.channel.invokeMethod('castDisconnect');
    await _closeVideo();
    selectedName = null;
  });
  Future<void> loadUrl(String text) => run(() async {
    final uri = Uri.tryParse(text.trim());
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      throw const FormatException(
        'Usa un enlace HTTP/HTTPS directo a un video, no una página web.',
      );
    }
    if (!connected) throw StateError('Primero selecciona tu TV.');
    final path = uri.path.toLowerCase();
    final mime = path.endsWith('.m3u8')
        ? 'application/x-mpegURL'
        : path.endsWith('.mpd')
        ? 'application/dash+xml'
        : path.endsWith('.webm')
        ? 'video/webm'
        : 'video/mp4';
    await PlatformBridge.channel.invokeMethod('castLoad', {
      'url': uri.toString(),
      'mime': mime,
      'title': 'Video de ScreenLink',
    });
    await _closeVideo();
    selectedName = 'Video por enlace';
  });
  Future<void> pickVideo() => run(() async {
    if (!connected) throw StateError('Primero selecciona tu TV.');
    final picked = await PlatformBridge.channel
        .invokeMapMethod<String, dynamic>('pickVideo');
    if (picked == null) return;
    final info = await platform.info();
    final ip = info['ip'] as String?;
    if (ip == null) {
      throw StateError('Conecta el celular al mismo Wi-Fi de la TV.');
    }
    await _closeVideo();
    final token = base64UrlEncode(
      List<int>.generate(24, (_) => Random.secure().nextInt(256)),
    );
    _server = VideoServer(
      File(picked['path'] as String),
      picked['mime'] as String,
      token,
    );
    await _server!.start();
    final url = 'http://$ip:${_server!.port}/video/$token';
    try {
      await PlatformBridge.channel.invokeMethod('castLoad', {
        'url': url,
        'mime': picked['mime'],
        'title': picked['name'],
      });
      selectedName = picked['name'] as String;
    } catch (_) {
      await _closeVideo();
      rethrow;
    }
  });
  Future<void> _closeVideo() async {
    final server = _server;
    _server = null;
    if (server == null) return;
    await server.close();
    try {
      await server.file.delete();
    } on FileSystemException {
      /* Cache may already be reclaimed by Android. */
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_closeVideo());
    super.dispose();
  }
}
