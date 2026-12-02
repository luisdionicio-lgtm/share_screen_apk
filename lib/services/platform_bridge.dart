import 'dart:io';

import 'package:flutter/services.dart';

import '../models/link_device.dart';

class PlatformBridge {
  static const channel = MethodChannel('screenlink/platform');
  static const events = EventChannel('screenlink/discovery');
  Stream<LinkDevice> get devices => events.receiveBroadcastStream().map(
    (event) => LinkDevice.fromMap(Map<Object?, Object?>.from(event as Map)),
  );
  Future<Map<String, dynamic>> info() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return {
        'name': Platform.localHostname,
        'wifi': true,
        'tv': false,
        'sdk': 0,
      };
    }
    return Map<String, dynamic>.from(
      await channel.invokeMapMethod<String, dynamic>('info') ?? {},
    );
  }

  Future<void> discover() => channel.invokeMethod('discover');
  Future<void> stopDiscovery() => channel.invokeMethod('stopDiscovery');
  Future<void> advertise(int port) =>
      channel.invokeMethod('advertise', {'port': port});
  Future<void> unadvertise() => channel.invokeMethod('unadvertise');
  Future<void> startCaptureService({bool microphone = false}) =>
      channel.invokeMethod('startCaptureService', {'microphone': microphone});
  Future<bool> captureActive() async =>
      await channel.invokeMethod<bool>('captureActive') ?? false;
  Future<bool> requestAudioPermission() async =>
      await channel.invokeMethod<bool>('requestAudioPermission') ?? false;
  Future<void> stopCaptureService() =>
      channel.invokeMethod('stopCaptureService');
}
