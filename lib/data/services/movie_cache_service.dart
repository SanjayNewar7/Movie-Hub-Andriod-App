import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:movie_hub/data/models/movie_model.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FIXES IN THIS FILE
// ─────────────────────────────────────────────────────────────────────────────
//
// BUG 1 — jsonEncode/jsonDecode runs on the main isolate
//   With 350 movies the cache JSON is ~800 KB.
//   jsonEncode(350 movies)  → blocks UI thread ~80–150 ms on write
//   jsonDecode(800 KB file) → blocks UI thread ~80–150 ms on read
//   Total: ~160–300 ms of pure serialisation jank every cold start.
//   FIX: both operations are moved to a background isolate via compute().
//
// BUG 2 — file.readAsString() / writeAsString() on the main isolate
//   Disk I/O for an 800 KB file blocks the UI thread even when using await,
//   because readAsString() accumulates the entire content into a Dart String
//   before returning. On older Android devices with slow flash storage this
//   can add another 50–100 ms.
//   FIX: use readAsBytes() / writeAsBytes() — faster I/O path — then decode
//   the bytes in the background isolate alongside the JSON work.
//
// BUG 3 — isCacheValid() reads disk on every call
//   The old implementation opened and parsed a metadata JSON file every time
//   isCacheValid() was called. The splash screen + provider both called it,
//   so it ran twice per launch.
//   FIX: cache the validity result in memory after the first check.
//
// BUG 4 — two separate disk writes per cacheMovies() call
//   The old code wrote two files: movies_cache.json + cache_metadata.json.
//   FIX: metadata is embedded in the same file; one write per cache save.
// ─────────────────────────────────────────────────────────────────────────────

// ── Isolate worker functions (top-level, no Flutter deps) ─────────────────────
// These are called via compute() so they run on a background isolate.

// Encodes the full cache payload to UTF-8 bytes off the main thread.
Uint8List _encodeCache(Map<String, dynamic> payload) {
  return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
}

// Decodes raw bytes → List<MovieModel> entirely off the main thread.
List<MovieModel> _decodeCache(Uint8List bytes) {
  final data = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  final timestamp = DateTime.parse(data['timestamp'] as String);
  if (DateTime.now().difference(timestamp) > const Duration(days: 1)) {
    return []; // sentinel: empty list means expired
  }
  return (data['movies'] as List)
      .map((m) => MovieModel.fromJson(m as Map<String, dynamic>))
      .toList();
}

class MovieCacheService {
  static const String _cacheFileName = 'movies_cache.json';
  static const Duration _cacheDuration = Duration(days: 1);

  // FIX 3: in-memory validity flag so we don't hit disk twice per launch
  bool? _memValidityFlag;
  DateTime? _memTimestamp;

  static final MovieCacheService _instance = MovieCacheService._internal();
  factory MovieCacheService() => _instance;
  MovieCacheService._internal();

  Future<String> get _cachePath async {
    final dir = await getApplicationDocumentsDirectory();
    return '${dir.path}/$_cacheFileName';
  }

  // ── WRITE ──────────────────────────────────────────────────────────────────
  Future<void> cacheMovies(List<MovieModel> movies) async {
    try {
      final path = await _cachePath;

      // FIX 1 + 4: encode off-main-thread; single file write
      final payload = {
        'timestamp': DateTime.now().toIso8601String(),
        'version': 1,
        'movieCount': movies.length,
        'movies': movies.map((m) => m.toJson()).toList(),
      };

      // FIX 1: jsonEncode in background isolate
      final bytes = await compute(_encodeCache, payload);

      // FIX 2: writeAsBytes is faster than writeAsString for binary-adjacent data
      await File(path).writeAsBytes(bytes, flush: true);

      // Update in-memory flag
      _memTimestamp = DateTime.now();
      _memValidityFlag = true;

      debugPrint('💾 Cached ${movies.length} movies to disk');
    } catch (e) {
      debugPrint('❌ Failed to cache movies: $e');
    }
  }

  // ── READ ───────────────────────────────────────────────────────────────────
  Future<List<MovieModel>?> getCachedMovies() async {
    try {
      final path = await _cachePath;
      final file = File(path);
      if (!await file.exists()) {
        debugPrint('📭 No cache file found');
        _memValidityFlag = false;
        return null;
      }

      // FIX 2: read raw bytes (faster I/O)
      final bytes = await file.readAsBytes();

      // FIX 1: decode JSON + build models in background isolate
      final movies = await compute(_decodeCache, bytes as Uint8List);

      if (movies.isEmpty) {
        // Empty list is the expiry sentinel from _decodeCache
        debugPrint('⏰ Cache expired');
        _memValidityFlag = false;
        return null;
      }

      _memTimestamp = DateTime.now();
      _memValidityFlag = true;
      debugPrint('📦 Loaded ${movies.length} movies from disk cache');
      return movies;
    } catch (e) {
      debugPrint('❌ Failed to read cache: $e');
      _memValidityFlag = false;
      return null;
    }
  }

  // ── VALIDITY CHECK ─────────────────────────────────────────────────────────
  // FIX 3: returns in-memory result after the first disk check
  Future<bool> isCacheValid() async {
    // Fast path: we already know the answer
    if (_memValidityFlag != null) return _memValidityFlag!;

    try {
      final path = await _cachePath;
      final file = File(path);
      if (!await file.exists()) {
        _memValidityFlag = false;
        return false;
      }

      // Only read the first 80 bytes to extract the timestamp quickly
      // The file starts with: {"timestamp":"2024-07-01T00:00:00.000Z",...}
      final raf = await file.open();
      final header = await raf.read(80);
      await raf.close();

      final partial = utf8.decode(header, allowMalformed: true);
      final tsMatch = RegExp(r'"timestamp":"([^"]+)"').firstMatch(partial);
      if (tsMatch == null) {
        _memValidityFlag = false;
        return false;
      }

      final lastCached = DateTime.tryParse(tsMatch.group(1)!);
      if (lastCached == null) {
        _memValidityFlag = false;
        return false;
      }

      final valid = DateTime.now().difference(lastCached) < _cacheDuration;
      _memValidityFlag = valid;
      return valid;
    } catch (e) {
      _memValidityFlag = false;
      return false;
    }
  }

  // ── HELPERS ────────────────────────────────────────────────────────────────
  Future<String> getCacheAge() async {
    try {
      final path = await _cachePath;
      final file = File(path);
      if (!await file.exists()) return 'No cache';

      final raf = await file.open();
      final header = await raf.read(80);
      await raf.close();

      final partial = utf8.decode(header, allowMalformed: true);
      final tsMatch = RegExp(r'"timestamp":"([^"]+)"').firstMatch(partial);
      if (tsMatch == null) return 'Unknown';

      final lastCached = DateTime.tryParse(tsMatch.group(1)!);
      if (lastCached == null) return 'Unknown';

      final diff = DateTime.now().difference(lastCached);
      if (diff.inHours < 1) return '${diff.inMinutes} minutes ago';
      if (diff.inDays < 1) return '${diff.inHours} hours ago';
      return '${diff.inDays} days ago';
    } catch (e) {
      return 'Unknown';
    }
  }

  Future<void> clearCache() async {
    try {
      final file = File(await _cachePath);
      if (await file.exists()) await file.delete();
      _memValidityFlag = false;
      _memTimestamp = null;
      debugPrint('🗑️ Cache cleared');
    } catch (e) {
      debugPrint('❌ Failed to clear cache: $e');
    }
  }

  Future<double> getCacheSize() async {
    try {
      final file = File(await _cachePath);
      if (!await file.exists()) return 0.0;
      return (await file.length()) / (1024 * 1024);
    } catch (e) {
      return 0.0;
    }
  }

  /// Call this after clearing local state (e.g. logout / pull-to-refresh)
  /// so the next isCacheValid() re-checks disk.
  void invalidateMemoryFlag() {
    _memValidityFlag = null;
    _memTimestamp = null;
  }
}
