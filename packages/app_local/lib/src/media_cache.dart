import 'dart:io';

import 'package:core/core.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

/// Caché de binarios en disco: descarga una vez (al registrarse, con
/// señal) y [localPath] resuelve la ruta offline después (RNF-6).
class FileMediaCache implements MediaCache {
  FileMediaCache(this._index);

  static const boxName = 'mediaIndex';

  /// url → nombre de archivo local.
  final Box<String> _index;

  Directory? _dir;
  HttpClient? _http;

  Future<Directory> _mediaDir() async {
    if (_dir != null) return _dir!;
    final support = await getApplicationSupportDirectory();
    _dir = Directory('${support.path}/media_cache');
    if (!_dir!.existsSync()) _dir!.createSync(recursive: true);
    return _dir!;
  }

  /// FNV-1a — nombre de archivo estable por URL sin dependencia crypto.
  static String _fileName(String url) {
    var hash = 0xcbf29ce484222325;
    for (final unit in url.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return 'm${hash.toRadixString(16)}';
  }

  @override
  Future<String?> localPath(String url) async {
    final name = _index.get(url);
    if (name == null) return null;
    final file = File('${(await _mediaDir()).path}/$name');
    return file.existsSync() ? file.path : null;
  }

  @override
  Future<int> prefetch(Iterable<String> urls) async {
    final http = _http ??= HttpClient();
    var saved = 0;
    for (final url in urls.toSet()) {
      if (url.isEmpty || _index.containsKey(url)) continue;
      try {
        final request =
            await http.getUrl(Uri.parse(url)).timeout(const Duration(
                seconds: 15));
        final response = await request.close();
        if (response.statusCode != 200) continue;
        final name = _fileName(url);
        final file = File('${(await _mediaDir()).path}/$name');
        await response.pipe(file.openWrite());
        await _index.put(url, name);
        saved++;
      } catch (_) {
        // Best-effort: una imagen que falla no detiene el paquete.
      }
    }
    return saved;
  }
}
