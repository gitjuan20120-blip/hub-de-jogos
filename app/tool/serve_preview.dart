import 'dart:io';

/// Servidor HTTP local minimalista para servir `build/web` em http://127.0.0.1:8080
Future<void> main(List<String> args) async {
  final port = args.isNotEmpty ? (int.tryParse(args.first) ?? 8080) : 8080;
  final webDir = Directory('build/web');
  if (!webDir.existsSync()) {
    stderr.writeln('Diretório build/web não encontrado. Rode: flutter build web');
    exit(1);
  }

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('PREVIEW_READY http://127.0.0.1:$port');

  await for (final req in server) {
    var relPath = Uri.decodeComponent(req.uri.path);
    if (relPath == '/' || relPath.isEmpty) relPath = '/index.html';
    final file = File('${webDir.path}$relPath');

    if (file.existsSync()) {
      req.response.headers.contentType = _contentTypeFor(file.path);
      req.response.headers.set('Cache-Control', 'no-cache');
      await req.response.addStream(file.openRead());
    } else {
      final index = File('${webDir.path}/index.html');
      req.response.headers.contentType = ContentType.html;
      await req.response.addStream(index.openRead());
    }
    await req.response.close();
  }
}

ContentType _contentTypeFor(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.html')) return ContentType.html;
  if (lower.endsWith('.js') || lower.endsWith('.mjs')) {
    return ContentType('application', 'javascript', charset: 'utf-8');
  }
  if (lower.endsWith('.css')) return ContentType('text', 'css', charset: 'utf-8');
  if (lower.endsWith('.json')) return ContentType.json;
  if (lower.endsWith('.wasm')) return ContentType('application', 'wasm');
  if (lower.endsWith('.png')) return ContentType('image', 'png');
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
    return ContentType('image', 'jpeg');
  }
  if (lower.endsWith('.svg')) return ContentType('image', 'svg+xml');
  if (lower.endsWith('.ttf')) return ContentType('font', 'ttf');
  if (lower.endsWith('.otf')) return ContentType('font', 'otf');
  return ContentType.binary;
}
