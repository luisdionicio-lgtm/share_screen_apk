import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scream_link/services/video_server.dart';

void main() {
  late Directory dir;
  late VideoServer server;
  late HttpClient client;
  late Uri uri;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('screenlink-range-test-');
    final file = File('${dir.path}/video.mp4');
    await file.writeAsBytes(List.generate(100, (i) => i));
    server = VideoServer(file, 'video/mp4', 'test-token');
    await server.start();
    uri = Uri.parse('http://127.0.0.1:${server.port}/video/test-token');
    client = HttpClient();
  });
  tearDown(() async {
    client.close(force: true);
    await server.close();
    await dir.delete(recursive: true);
  });
  test('TV can read the selected video and seek with a byte range', () async {
    final req = await client.getUrl(uri);
    req.headers.set('Range', 'bytes=10-19');
    final response = await req.close();
    expect(response.statusCode, 206);
    expect(response.headers.value('Content-Range'), 'bytes 10-19/100');
    expect(
      await response.expand((b) => b).toList(),
      List.generate(10, (i) => i + 10),
    );
  });
  test(
    'Suffix and open ranges work; invalid and multiple ranges are rejected',
    () async {
      for (final input in ['bytes=-5', 'bytes=95-']) {
        final req = await client.getUrl(uri);
        req.headers.set('Range', input);
        final response = await req.close();
        expect(response.statusCode, 206);
        expect(await response.expand((b) => b).toList(), [95, 96, 97, 98, 99]);
      }
      for (final input in [
        'bytes=100-',
        'bytes=20-10',
        'bytes=1-2,4-5',
        'bytes=-0',
        'bytes=-',
      ]) {
        final req = await client.getUrl(uri);
        req.headers.set('Range', input);
        final response = await req.close();
        expect(response.statusCode, 416);
        await response.drain<void>();
      }
    },
  );
  test('HEAD returns length without bytes and a different token cannot read the file', () async {
    final head = await client.openUrl('HEAD', uri);
    final response = await head.close();
    expect(response.statusCode, 200);
    expect(response.contentLength, 100);
    expect(await response.toList(), isEmpty);
    final req = await client.getUrl(uri.replace(path: '/video/wrong-token'));
    final denied = await req.close();
    expect(denied.statusCode, 404);
    await denied.drain<void>();
  });
}
