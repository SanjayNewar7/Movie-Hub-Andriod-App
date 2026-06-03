// lib/data/services/movie_cache_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:path_provider/path_provider.dart';
import 'package:movie_hub/data/models/movie_model.dart';

class MovieCacheService {
  static const String _cacheFileName = 'movies_cache.json';
  static const String _cacheMetadataFile = 'cache_metadata.json';
  static const Duration _cacheDuration = Duration(days: 1);

  // Singleton pattern
  static final MovieCacheService _instance = MovieCacheService._internal();
  factory MovieCacheService() => _instance;
  MovieCacheService._internal();

  /// Save movies to disk cache
  Future<void> cacheMovies(List<MovieModel> movies) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');

      final cacheData = {
        'timestamp': DateTime.now().toIso8601String(),
        'version': 1,
        'movieCount': movies.length,
        'movies': movies.map((m) => m.toJson()).toList(),
      };

      await file.writeAsString(
        jsonEncode(cacheData),
        flush: true,
      );

      // Save metadata separately for quick checks
      final metadataFile = File('${dir.path}/$_cacheMetadataFile');
      final metadata = {
        'lastCached': DateTime.now().toIso8601String(),
        'movieCount': movies.length,
      };
      await metadataFile.writeAsString(jsonEncode(metadata));

      debugPrint('💾 Cached ${movies.length} movies to disk');
    } catch (e) {
      debugPrint('❌ Failed to cache movies: $e');
    }
  }

  /// Get cached movies from disk
  Future<List<MovieModel>?> getCachedMovies() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');

      if (!await file.exists()) {
        debugPrint('📭 No cache file found');
        return null;
      }

      final contents = await file.readAsString();
      final data = jsonDecode(contents);

      // Check if cache is expired
      final timestamp = DateTime.parse(data['timestamp']);
      final isExpired = DateTime.now().difference(timestamp) > _cacheDuration;

      if (isExpired) {
        debugPrint('⏰ Cache expired (${DateTime.now().difference(timestamp).inHours} hours old)');
        return null;
      }

      final movies = (data['movies'] as List)
          .map((m) => MovieModel.fromJson(m as Map<String, dynamic>))
          .toList();

      debugPrint('📦 Loaded ${movies.length} movies from disk cache (${DateTime.now().difference(timestamp).inMinutes} min old)');
      return movies;
    } catch (e) {
      debugPrint('❌ Failed to read cache: $e');
      return null;
    }
  }

  /// Check if cache is valid without loading full data
  Future<bool> isCacheValid() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheMetadataFile');

      if (!await file.exists()) return false;

      final contents = await file.readAsString();
      final metadata = jsonDecode(contents);
      final lastCached = DateTime.parse(metadata['lastCached']);

      return DateTime.now().difference(lastCached) < _cacheDuration;
    } catch (e) {
      return false;
    }
  }

  /// Get cache age in human readable format
  Future<String> getCacheAge() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheMetadataFile');

      if (!await file.exists()) return 'No cache';

      final contents = await file.readAsString();
      final metadata = jsonDecode(contents);
      final lastCached = DateTime.parse(metadata['lastCached']);
      final diff = DateTime.now().difference(lastCached);

      if (diff.inHours < 1) return '${diff.inMinutes} minutes ago';
      if (diff.inDays < 1) return '${diff.inHours} hours ago';
      return '${diff.inDays} days ago';
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Clear the cache
  Future<void> clearCache() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');
      final metadataFile = File('${dir.path}/$_cacheMetadataFile');

      if (await file.exists()) await file.delete();
      if (await metadataFile.exists()) await metadataFile.delete();

      debugPrint('🗑️ Cache cleared');
    } catch (e) {
      debugPrint('❌ Failed to clear cache: $e');
    }
  }

  /// Get cache size in megabytes
  Future<double> getCacheSize() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cacheFileName');

      if (!await file.exists()) return 0.0;

      final size = await file.length();
      return size / (1024 * 1024); // Convert to MB
    } catch (e) {
      return 0.0;
    }
  }
}