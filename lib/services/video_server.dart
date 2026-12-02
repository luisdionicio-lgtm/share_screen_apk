import 'dart:io';

/// Serves only the selected file behind an unguessable URL, including TV range requests.
class VideoServer {
  VideoServer(this.file, this.mime, this.token);
  final File file;
  final String mime;
  final String token;
  HttpServer? _server;
  int get port => _server!.port;
  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    _server!.listen(_serve);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      if (request.uri.path != '/video/$token') {
        response.statusCode = 404;
        await response.close();
        return;
      }
      response.headers.set('Access-Control-Allow-Origin', '*');
      response.headers.set('Access-Control-Allow-Headers', 'Range');
      response.headers.set(
        'Access-Control-Expose-Headers',
        'Content-Length, Content-Range, Accept-Ranges',
      );
      if (request.method == 'OPTIONS') {
        response.statusCode = 204;
        await response.close();
        return;
      }
      if (!['GET', 'HEAD'].contains(request.method)) {
        response.statusCode = 405;
        await response.close();
        return;
      }
      final length = await file.length();
      response.headers.set('Accept-Ranges', 'bytes');
      response.headers.contentType = ContentType.parse(mime);
      response.headers.set('Cache-Control', 'no-store');
      int start = 0, end = length - 1;
      final range = request.headers.value(HttpHeaders.rangeHeader);
      if (range != null) {
        final match = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(range);
        bool valid = match != null && length > 0;
        if (valid) {
          final first = match.group(1)!;
          final last = match.group(2)!;
          if (first.isEmpty) {
            final suffix = int.tryParse(last);
            if (suffix == null || suffix <= 0) {
              valid = false;
            } else {
              start = (length - suffix).clamp(0, length - 1);
            }
          } else {
            start = int.tryParse(first) ?? length;
            if (last.isNotEmpty) end = int.tryParse(last) ?? -1;
            valid = start < length && end >= start;
            end = end.clamp(0, length - 1);
          }
        }
        if (!valid) {
          response.statusCode = 416;
          response.headers.set('Content-Range', 'bytes */$length');
          await response.close();
          return;
        }
        response.statusCode = 206;
        response.headers.set('Content-Range', 'bytes $start-$end/$length');
      }
      response.contentLength = length == 0 ? 0 : end - start + 1;
      if (request.method == 'GET' && length > 0) {
        await response.addStream(file.openRead(start, end + 1));
      }
      await response.close();
    } catch (_) {
      try {
        await response.close();
      } catch (_) {}
    }
  }

  Future<void> close() async {
    await _server?.close(force: true);
    _server = null;
  }
}
