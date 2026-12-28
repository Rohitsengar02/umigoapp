import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Small snapshots of the real lives you watched, kept on this phone. The server
/// forgets a live's picture when it ends, so Watch history needs its own copy.
class WatchThumbs extends ChangeNotifier {
  WatchThumbs._();
  static final WatchThumbs I = WatchThumbs._();

  static const _key = 'watchThumbs', _max = 12, _width = 220;

  /// hostId -> PNG, oldest first.
  final Map<String, Uint8List> _thumbs = {};

  Uint8List? operator [](String hostId) => _thumbs[hostId];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      for (final s in p.getStringList(_key) ?? const <String>[]) {
        final i = s.indexOf('|');
        if (i > 0) _thumbs[s.substring(0, i)] = base64Decode(s.substring(i + 1));
      }
      notifyListeners();
    } catch (_) {}
  }

  /// Keeps the live's current snapshot at [url] for [hostId].
  Future<void> capture(String hostId, String url) async {
    if (hostId.isEmpty || !url.startsWith('http')) return;
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return;
      final codec = await ui.instantiateImageCodec(r.bodyBytes, targetWidth: _width);
      final image = (await codec.getNextFrame()).image;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data != null) put(hostId, data.buffer.asUint8List());
    } catch (_) {
      // no snapshot yet; the card shows the host's initial instead
    }
  }

  void put(String hostId, Uint8List png) {
    _thumbs.remove(hostId);
    _thumbs[hostId] = png;
    while (_thumbs.length > _max) {
      _thumbs.remove(_thumbs.keys.first);
    }
    _save();
  }

  void remove(String hostId) {
    if (_thumbs.remove(hostId) != null) _save();
  }

  void clear() {
    _thumbs.clear();
    _save();
  }

  void _save() {
    notifyListeners();
    SharedPreferences.getInstance()
        .then((p) => p.setStringList(_key, [for (final e in _thumbs.entries) '${e.key}|${base64Encode(e.value)}']))
        .catchError((_) => false);
  }
}
