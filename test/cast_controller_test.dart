import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scream_link/services/cast_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Cast loads only a connected receiver and a valid direct media URL',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('screenlink/platform'),
            (call) async {
              calls.add(call);
              if (call.method == 'castStatus') {
                return {'connected': true, 'name': 'TV Cast'};
              }
              return null;
            },
          );
      final c = CastController();
      await c.loadUrl('https://example.com/movie.mp4');
      expect(c.error, contains('Primero selecciona tu TV'));
      expect(calls.where((c) => c.method == 'castLoad'), isEmpty);
      await c.loadUrl('file:///private/movie.mp4');
      expect(c.error, contains('HTTP/HTTPS'));
      await c.loadUrl('https://example.com/movie.m3u8');
      final load = calls.singleWhere((c) => c.method == 'castLoad');
      expect(load.arguments['mime'], 'application/x-mpegURL');
      expect(c.error, isNull);
      c.dispose();
    },
  );
}
